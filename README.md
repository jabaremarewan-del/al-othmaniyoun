# تطبيق العثمانيون (Al-Othmaniyoun)

تطبيق مراسلة فورية شبيه بالواتساب بواجهة عربية كاملة (RTL) وهوية عثمانية باللون الزمردي والذهبي.

## أبرز المميزات

1. **صلاحيات المالك والبلاغات (`OwnerDashboardScreen`)**
   - استقبال بلاغات المستخدمين والرسائل فورياً مع إشعار مخصص عبر القناة `ch_reports_owner`.
   - مراجعة البلاغات (حل / قيد المراجعة / رفض / حذف الرسالة المسيئة / حظر المستخدم).
   - إدارة المستخدمين (بحث، حظر/فك الحظر، توثيق الحسابات، ترقية المشرفين).
   - إرسال إعلانات رسمية لجميع المستخدمين عبر قناة `ch_announcements`.
   - ضبط رقم المالك داخل [app_config.dart](lib/config/app_config.dart).

2. **التسجيل بالهاتف وكود 6 أرقام (Firebase Phone Auth)**
   - رمز الدولة الافتراضي: **السودان (`+249`)** مع دعم باقي الدول العربية والعالمية.
   - شاشة إدخال كود من 6 أرقام مع دعم اللصق، التحقق التلقائي، وعداد إعادة الإرسال.
   - يعمل التطبيق في **وضع معاينة محلي** تلقائياً إذا لم يُضَف `google-services.json` بعد، وبمجرد إضافته يعمل Firebase الحقيقي تلقائياً دون تعديل الكود.

3. **قنوات إشعارات أندرويد + النغمات المخصصة + FCM في الخلفية**
   - 6 نغمات مخصصة مدمجة داخل `android/app/src/main/res/raw/*.wav` ومحمية بملف `keep.xml`:
     - `tone_ottoman_chime` — نغمة العثماني (`ch_msg_tone_ottoman_chime`)
     - `tone_crescent_bell` — جرس الهلال (`ch_msg_tone_crescent_bell`)
     - `tone_classic_ping` — رنين كلاسيكي (`ch_msg_tone_classic_ping`)
     - `tone_warm_oud` — وتر العود (`ch_msg_tone_warm_oud`)
     - `tone_royal_alert` — تنبيه سلطاني (`ch_msg_tone_royal_alert`)
     - `tone_gentle_drop` — قطرة هادئة (`ch_msg_tone_gentle_drop`)
     - بالإضافة إلى `system_default` و `silent`.
   - يتم تسجيل جميع القنوات في `AlOthmaniyounApp.onCreate()` قبل وصول أي إشعار FCM.
   - شاشة **النغمات والإشعارات** تتيح اختيار النغمة العامة أو **نغمة مخصصة لكل شخص/محادثة**، ومعاينة النغمة، وإرسال إشعار تجريبي حقيقي عبر القناة، وطلب إذن الإشعارات وتجاوز تحسين البطارية.

---

## ربط مشروع Firebase الحقيقي (مجاني 100% بدون بطاقة)

1. أنشئ مشروعاً في [Firebase Console](https://console.firebase.google.com) (خطة Spark المجانية — لا تتطلب بطاقة بنكية).
2. أضف تطبيق Android بالمعرف: `com.alothmaniyoun.al_othmaniyoun`.
3. حمّل `google-services.json` وضعه في:
   `android/app/google-services.json`
   (أو أضفه في GitHub Secrets باسم `GOOGLE_SERVICES_JSON`).
4. فعّل:
   - **Authentication → Sign-in method → Email/Password** (يدعم الدخول **برقم الهاتف + كلمة المرور** أو **البريد + كلمة المرور** مجاناً 100% بدون رسائل SMS أو بطاقة!).
   - **Cloud Firestore** (وانشر القواعد من `firebase/firestore.rules`).
   - **Cloud Messaging (FCM)**.
5. لتفعيل صلاحية المالك في Firestore: بعد تسجيل دخولك الأول برقمك `+249127558891` افتح **Firestore → users → حسابك** وغيّر حقل `role` إلى `owner` (مرة واحدة فقط).
6. اختياري: إذا رغبت لاحقاً بتفعيل كود SMS الحقيقي، فعّل `Phone` في Firebase (يتطلب خطة Blaze).
7. انشر دوال Cloud Functions من مجلد `firebase/functions`:
   ```bash
   cd firebase/functions
   npm install
   firebase deploy --only functions,firestore:rules
   ```

---

## استخراج ملف الـ APK محلياً

```bash
flutter build apk --release
```
أو عبر السكربت الجاهز:
```bash
./scripts/build_apk.sh
```
الملف النهائي يُحفظ في:
`build/app/outputs/flutter-apk/app-release.apk`
ونسخة باسم `dist/AlOthmaniyoun-release.apk`.

---

## البناء التلقائي ورابط التحميل المباشر (GitHub Actions)

المشروع يحتوي على ملف `.github/workflows/build-apk.yml`. بمجرد رفع المشروع إلى مستودع GitHub:

1. (اختياري) أضف Secret باسم `GOOGLE_SERVICES_JSON` يحتوي على نص ملف `google-services.json`.
2. (اختياري) أضف أسرار التوقيع: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `ANDROID_STORE_PASSWORD`.
3. عند كل `push` على `main` أو `tag` مثل `v1.0.0`، سيقوم GitHub Actions ببناء ملف الـ APK ونشر Release تلقائياً برابط تحميل مباشر:

```
https://github.com/<USERNAME>/<REPO>/releases/latest/download/AlOthmaniyoun-release.apk
```
