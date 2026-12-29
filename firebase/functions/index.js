const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

const VALID_TONES = new Set([
  "tone_ottoman_chime",
  "tone_crescent_bell",
  "tone_classic_ping",
  "tone_warm_oud",
  "tone_royal_alert",
  "tone_gentle_drop",
  "system_default",
  "silent",
]);

function normalizeTone(toneId) {
  return VALID_TONES.has(toneId) ? toneId : "tone_ottoman_chime";
}

function soundForTone(toneId) {
  if (toneId === "silent") return undefined;
  if (toneId === "system_default") return "default";
  return toneId; // matches android/app/src/main/res/raw/<toneId>.wav
}

/**
 * 1) عند إنشاء رسالة جديدة في أي محادثة:
 *    تبحث الدالة عن النغمة المخصصة للمُرسل لدى كل مستلم (notificationPrefs/{senderId})
 *    أو تستخدم النغمة العامة للمستلم (globalToneId)، ثم ترسل إشعار FCM عالي الأولوية
 *    مع android.notification.channelId المطابق لقنوات التطبيق المُنشأة في AlOthmaniyounApp.onCreate().
 *    هذا يضمن تشغيل النغمة المخصصة حتى لو كان التطبيق مغلقاً تماماً في الخلفية!
 */
exports.onNewMessageSendFcm = onDocumentCreated(
  "chats/{chatId}/messages/{msgId}",
  async (event) => {
    const msg = event.data?.data();
    if (!msg) return;

    const chatId = event.params.chatId;
    const senderId = msg.senderId;
    const senderName = msg.senderName || "العثمانيون";
    const text = msg.isDeleted ? "تم حذف رسالة" : msg.text || "رسالة جديدة";

    const chatSnap = await db.collection("chats").doc(chatId).get();
    if (!chatSnap.exists) return;
    const chat = chatSnap.data();
    const recipients = (chat.participants || []).filter((uid) => uid !== senderId);

    for (const uid of recipients) {
      const userSnap = await db.collection("users").doc(uid).get();
      if (!userSnap.exists) continue;
      const user = userSnap.data();
      if (!user.fcmToken || user.isBanned) continue;

      // Per-contact custom tone overrides global tone
      const prefSnap = await db
        .collection("users")
        .doc(uid)
        .collection("notificationPrefs")
        .doc(senderId)
        .get();

      const chosenTone = normalizeTone(
        prefSnap.exists && prefSnap.data()?.toneId
          ? prefSnap.data().toneId
          : user.globalToneId
      );
      const channelId = `ch_msg_${chosenTone}`;
      const sound = soundForTone(chosenTone);

      const androidNotification = {
        channelId,
        icon: "ic_stat_ottoman",
        color: "#D4AF37",
        clickAction: "FLUTTER_NOTIFICATION_CLICK",
        priority: chosenTone === "silent" ? "low" : "high",
        visibility: "public",
      };
      if (sound) {
        androidNotification.sound = sound;
      }

      await admin.messaging().send({
        token: user.fcmToken,
        notification: {
          title: chat.isGroup ? `${chat.title} • ${senderName}` : senderName,
          body: text,
        },
        data: {
          type: "message",
          chatId,
          senderId,
          senderName,
          title: chat.isGroup ? `${chat.title} • ${senderName}` : senderName,
          body: text,
          channelId,
          toneId: chosenTone,
        },
        android: {
          priority: chosenTone === "silent" ? "normal" : "high",
          notification: androidNotification,
        },
      });
    }
  }
);

/**
 * 2) عند إرسال أي بلاغ: تنبيه فوري وعالي الأولوية لجميع أجهزة المالك عبر قناة ch_reports_owner.
 */
exports.onNewReportNotifyOwner = onDocumentCreated(
  "reports/{reportId}",
  async (event) => {
    const report = event.data?.data();
    if (!report) return;

    const ownersSnap = await db
      .collection("users")
      .where("role", "==", "owner")
      .get();

    const tokens = [];
    ownersSnap.forEach((doc) => {
      const t = doc.data()?.fcmToken;
      if (t) tokens.push(t);
    });
    if (tokens.length === 0) return;

    await admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title: "بلاغ جديد - لوحة المالك",
        body: `${report.reporterName || "مستخدم"} أبلغ عن ${report.targetUserName || "حساب"} (${report.reason || "بلاغ"})`,
      },
      data: {
        type: "report",
        reportId: event.params.reportId,
        channelId: "ch_reports_owner",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "ch_reports_owner",
          sound: "tone_royal_alert",
          icon: "ic_stat_ottoman",
          color: "#C0392B",
          priority: "high",
          visibility: "public",
        },
      },
    });
  }
);

/**
 * 3) عند نشر إعلان رسمي من المالك: إرسال إشعار للجميع عبر قناة ch_announcements.
 */
exports.onNewAnnouncementBroadcast = onDocumentCreated(
  "announcements/{annId}",
  async (event) => {
    const ann = event.data?.data();
    if (!ann) return;

    const usersSnap = await db.collection("users").get();
    const tokens = [];
    usersSnap.forEach((doc) => {
      const u = doc.data();
      if (u?.fcmToken && !u.isBanned) tokens.push(u.fcmToken);
    });
    if (tokens.length === 0) return;

    // FCM multicast limit is 500 tokens per call
    for (let i = 0; i < tokens.length; i += 500) {
      const batch = tokens.slice(i, i + 500);
      await admin.messaging().sendEachForMulticast({
        tokens: batch,
        notification: {
          title: `إعلان رسمي: ${ann.title || "العثمانيون"}`,
          body: ann.body || "",
        },
        data: {
          type: "announcement",
          channelId: "ch_announcements",
        },
        android: {
          priority: "high",
          notification: {
            channelId: "ch_announcements",
            sound: "tone_crescent_bell",
            icon: "ic_stat_ottoman",
            color: "#D4AF37",
            priority: "high",
            visibility: "public",
          },
        },
      });
    }
  }
);
