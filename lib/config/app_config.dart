class AppConfig {
  static const String appName = 'العثمانيون';
  static const String appTagline = 'مراسلة آمنة وسريعة بهوية عربية';
  static const String defaultCountryIso = 'SD';
  static const String defaultDialCode = '+249';

  /// رقم هاتف مالك تطبيق العثمانيون الوحيد بصيغة دولية كاملة.
  static const List<String> ownerPhones = [
    '+249127558891',
  ];

  /// معرف القناة الافتراضية المطابق لملف AndroidManifest.xml و NotificationChannelHelper.kt
  static const String defaultToneId = 'tone_ottoman_chime';
  static const String reportsChannelId = 'ch_reports_owner';
  static const String announcementsChannelId = 'ch_announcements';

  /// اسم القناة الأصلية (MethodChannel) للتواصل مع كود Kotlin
  static const String notificationMethodChannel = 'com.alothmaniyoun/notifications';

  static const String versionLabel = '1.0.0';

  static bool isOwnerPhone(String phone) {
    final normalized = phone.replaceAll(RegExp(r'\s+|-'), '');
    return ownerPhones.any((p) => p.replaceAll(RegExp(r'\s+|-'), '') == normalized);
  }
}
