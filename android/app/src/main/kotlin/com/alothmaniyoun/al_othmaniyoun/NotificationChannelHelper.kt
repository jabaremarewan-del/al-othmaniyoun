package com.alothmaniyoun.al_othmaniyoun

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationChannelGroup
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat

data class ToneSpec(
    val id: String,
    val titleAr: String,
    val descriptionAr: String,
    val rawName: String?,
    val isSilent: Boolean = false
) {
    val channelId: String
        get() = "ch_msg_$id"
}

object NotificationChannelHelper {
    const val GROUP_MESSAGES = "al_othmaniyoun_messages"
    const val GROUP_ADMIN = "al_othmaniyoun_admin"
    const val CHANNEL_REPORTS = "ch_reports_owner"
    const val CHANNEL_ANNOUNCEMENTS = "ch_announcements"
    const val DEFAULT_TONE_ID = "tone_ottoman_chime"

    private const val PREFS_NAME = "FlutterSharedPreferences"
    private const val KEY_GLOBAL_TONE = "flutter.tone_global_default"
    private const val KEY_CONTACT_PREFIX = "flutter.tone_contact_"

    private var previewPlayer: MediaPlayer? = null

    val TONES: List<ToneSpec> = listOf(
        ToneSpec(
            id = "tone_ottoman_chime",
            titleAr = "نغمة العثماني",
            descriptionAr = "مقام حجازي هادئ ومميز",
            rawName = "tone_ottoman_chime"
        ),
        ToneSpec(
            id = "tone_crescent_bell",
            titleAr = "جرس الهلال",
            descriptionAr = "رنين معدني مزدوج واضح",
            rawName = "tone_crescent_bell"
        ),
        ToneSpec(
            id = "tone_classic_ping",
            titleAr = "رنين كلاسيكي",
            descriptionAr = "تنبيه مراسلة سريع وخفيف",
            rawName = "tone_classic_ping"
        ),
        ToneSpec(
            id = "tone_warm_oud",
            titleAr = "وتر العود",
            descriptionAr = "نغمة دافئة بنبض شرقي",
            rawName = "tone_warm_oud"
        ),
        ToneSpec(
            id = "tone_royal_alert",
            titleAr = "تنبيه سلطاني",
            descriptionAr = "نغمة صاعدة عالية الوضوح",
            rawName = "tone_royal_alert"
        ),
        ToneSpec(
            id = "tone_gentle_drop",
            titleAr = "قطرة هادئة",
            descriptionAr = "صوت قطرة ناعم ولطيف",
            rawName = "tone_gentle_drop"
        ),
        ToneSpec(
            id = "system_default",
            titleAr = "نغمة النظام الافتراضية",
            descriptionAr = "استخدام نغمة إشعارات الهاتف",
            rawName = null
        ),
        ToneSpec(
            id = "silent",
            titleAr = "صامت",
            descriptionAr = "إشعار مرئي بدون صوت",
            rawName = null,
            isSilent = true
        )
    )

    fun findTone(toneId: String?): ToneSpec {
        return TONES.firstOrNull { it.id == toneId } ?: TONES.first()
    }

    fun soundUri(context: Context, tone: ToneSpec): Uri? {
        if (tone.isSilent) return null
        val raw = tone.rawName ?: return RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        val resId = context.resources.getIdentifier(raw, "raw", context.packageName)
        if (resId == 0) {
            return RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        }
        return Uri.parse("android.resource://${context.packageName}/raw/$raw")
    }

    fun ensureAllChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        // Create organized channel groups visible in Android system settings
        manager.createNotificationChannelGroup(
            NotificationChannelGroup(GROUP_MESSAGES, "رسائل العثمانيون")
        )
        manager.createNotificationChannelGroup(
            NotificationChannelGroup(GROUP_ADMIN, "البلاغات والإعلانات الإدارية")
        )

        val audioAttributes = AudioAttributes.Builder()
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .build()

        val vibrationPattern = longArrayOf(0, 220, 120, 220)
        val goldColor = ContextCompat.getColor(context, R.color.ottoman_gold)

        // One immutable high-importance channel per tone so Android OS always plays
        // the exact custom sound even when the app is completely killed.
        for (tone in TONES) {
            val importance = if (tone.isSilent) {
                NotificationManager.IMPORTANCE_LOW
            } else {
                NotificationManager.IMPORTANCE_HIGH
            }
            val channel = NotificationChannel(
                tone.channelId,
                "رسائل - ${tone.titleAr}",
                importance
            ).apply {
                description = "إشعارات الرسائل باستخدام: ${tone.titleAr}"
                group = GROUP_MESSAGES
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setShowBadge(true)
                enableLights(true)
                lightColor = goldColor
                if (tone.isSilent) {
                    setSound(null, null)
                    enableVibration(false)
                } else {
                    setSound(soundUri(context, tone), audioAttributes)
                    enableVibration(true)
                    this.vibrationPattern = vibrationPattern
                }
            }
            manager.createNotificationChannel(channel)
        }

        // Dedicated high-priority channel for Owner Reports
        val reportTone = findTone("tone_royal_alert")
        val reportsChannel = NotificationChannel(
            CHANNEL_REPORTS,
            "بلاغات المالك",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "تنبيهات فورية للبلاغات الواردة لمالك تطبيق العثمانيون"
            group = GROUP_ADMIN
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            setShowBadge(true)
            enableLights(true)
            lightColor = Color.RED
            enableVibration(true)
            this.vibrationPattern = longArrayOf(0, 300, 100, 300, 100, 300)
            setSound(soundUri(context, reportTone), audioAttributes)
        }
        manager.createNotificationChannel(reportsChannel)

        // Dedicated channel for global Owner Announcements
        val announceTone = findTone("tone_crescent_bell")
        val announceChannel = NotificationChannel(
            CHANNEL_ANNOUNCEMENTS,
            "إعلانات العثمانيون",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "الإعلانات والتحديثات الرسمية من إدارة تطبيق العثمانيون"
            group = GROUP_ADMIN
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            setShowBadge(true)
            enableLights(true)
            lightColor = goldColor
            enableVibration(true)
            this.vibrationPattern = longArrayOf(0, 200, 150, 200)
            setSound(soundUri(context, announceTone), audioAttributes)
        }
        manager.createNotificationChannel(announceChannel)
    }

    fun resolveToneIdForSender(context: Context, senderId: String?): String {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (!senderId.isNullOrBlank()) {
            val custom = prefs.getString("$KEY_CONTACT_PREFIX$senderId", null)
            if (!custom.isNullOrBlank() && TONES.any { it.id == custom }) {
                return custom
            }
        }
        val global = prefs.getString(KEY_GLOBAL_TONE, DEFAULT_TONE_ID)
        return if (!global.isNullOrBlank() && TONES.any { it.id == global }) global else DEFAULT_TONE_ID
    }

    fun playTonePreview(context: Context, toneId: String) {
        stopPreview()
        val tone = findTone(toneId)
        if (tone.isSilent) return
        val uri = soundUri(context, tone) ?: return
        try {
            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .build()
                )
                setDataSource(context, uri)
                setOnCompletionListener {
                    it.release()
                    if (previewPlayer === it) previewPlayer = null
                }
                prepare()
                start()
            }
            previewPlayer = player
        } catch (_: Exception) {
            previewPlayer = null
        }
    }

    fun stopPreview() {
        try {
            previewPlayer?.stop()
            previewPlayer?.release()
        } catch (_: Exception) {
        } finally {
            previewPlayer = null
        }
    }

    fun sendNativeTestNotification(
        context: Context,
        title: String,
        body: String,
        toneId: String,
        senderId: String? = null,
        channelOverride: String? = null
    ) {
        ensureAllChannels(context)
        val tone = findTone(toneId)
        val channelId = channelOverride ?: tone.channelId

        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            if (!senderId.isNullOrBlank()) {
                putExtra("chatId", senderId)
            }
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            (System.currentTimeMillis() % 100000).toInt(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_stat_ottoman)
            .setColor(ContextCompat.getColor(context, R.color.ottoman_gold))
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setPriority(
                if (tone.isSilent) NotificationCompat.PRIORITY_LOW
                else NotificationCompat.PRIORITY_HIGH
            )

        if (!tone.isSilent) {
            val uri = soundUri(context, tone)
            if (uri != null && Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                builder.setSound(uri)
            }
        }

        val notifId = (System.currentTimeMillis() % 1_000_000).toInt()
        try {
            NotificationManagerCompat.from(context).notify(notifId, builder.build())
        } catch (_: SecurityException) {
            // POST_NOTIFICATIONS not yet granted on Android 13+
        }
    }

    fun openChannelSettings(context: Context, channelId: String) {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                putExtra(Settings.EXTRA_CHANNEL_ID, channelId)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:${context.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        }
        context.startActivity(intent)
    }

    fun openAppNotificationSettings(context: Context) {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:${context.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        }
        context.startActivity(intent)
    }

    fun isIgnoringBatteryOptimizations(context: Context): Boolean {
        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(context.packageName)
    }

    fun requestIgnoreBatteryOptimizations(context: Context) {
        try {
            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                data = Uri.parse("package:${context.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        } catch (_: Exception) {
            val fallback = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(fallback)
        }
    }

    fun getChannelsInfo(context: Context): List<Map<String, Any>> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return emptyList()
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return manager.notificationChannels.map { ch ->
            mapOf(
                "id" to ch.id,
                "name" to (ch.name?.toString() ?: ch.id),
                "importance" to ch.importance,
                "sound" to (ch.sound?.toString() ?: "silent"),
                "vibration" to ch.shouldVibrate()
            )
        }
    }
}
