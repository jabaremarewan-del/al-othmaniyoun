import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/ottoman_theme.dart';
import '../owner/owner_dashboard_screen.dart';
import 'notification_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  final AppState appState;
  final bool embedded;

  const SettingsScreen({
    super.key,
    required this.appState,
    this.embedded = false,
  });

  void _showFirebaseSetupDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('ربط مشروع Firebase الحقيقي'),
        content: const SingleChildScrollView(
          child: Text(
            'لتفعيل رسائل OTP الحقيقية وقاعدة البيانات Firestore والإشعارات عبر السحابة:\n\n'
            '1) أنشئ مشروعاً في Firebase Console.\n'
            '2) أضف تطبيق أندرويد بالمعرف:\n'
            'com.alothmaniyoun.al_othmaniyoun\n\n'
            '3) حمّل ملف google-services.json وضعه داخل:\n'
            'android/app/google-services.json\n'
            '(أو أضفه في GitHub Secrets باسم GOOGLE_SERVICES_JSON).\n\n'
            '4) فعّل Phone Authentication و Firestore و Cloud Messaging.\n'
            '5) انشر Cloud Function المرفقة في firebase/functions لإرسال FCM مع النغمات المخصصة حتى والتطبيق مغلق تماماً.\n'
            '6) عدّل رقم المالك في lib/config/app_config.dart.',
            style: TextStyle(height: 1.55, fontSize: 13.5),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final user = appState.currentUser;
        final globalTone = NotificationTone.byId(appState.notifications.globalToneId);

        final content = ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (user != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Color(user.avatarColor),
                        child: Text(
                          user.initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    user.name,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (user.isVerified) ...[
                                  const SizedBox(width: 5),
                                  const Icon(Icons.verified_rounded,
                                      color: OttomanColors.gold, size: 18),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.phone,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                color: OttomanColors.mutedText,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              user.isOwner ? 'مالك التطبيق 👑' : user.bio,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: user.isOwner
                                    ? OttomanColors.emerald
                                    : OttomanColors.mutedText,
                                fontWeight:
                                    user.isOwner ? FontWeight.w700 : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),

            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.music_note_rounded,
                        color: OttomanColors.emerald),
                    title: const Text('النغمات والإشعارات المخصصة'),
                    subtitle: Text('النغمة العامة: ${globalTone.titleAr}'),
                    trailing: const Icon(Icons.chevron_left_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            NotificationSettingsScreen(appState: appState),
                      ),
                    ),
                  ),
                  if (appState.isOwner) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.shield_rounded,
                          color: OttomanColors.gold),
                      title: const Text('لوحة تحكم المالك والبلاغات'),
                      subtitle: Text('بلاغات مفتوحة: ${appState.openReportsCount}'),
                      trailing: const Icon(Icons.chevron_left_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => OwnerDashboardScreen(appState: appState),
                        ),
                      ),
                    ),
                  ],
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.dark_mode_rounded),
                    title: const Text('الوضع الليلي'),
                    value: appState.isDarkMode,
                    onChanged: (_) => appState.toggleDarkMode(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      appState.firebaseReady
                          ? Icons.cloud_done_rounded
                          : Icons.cloud_off_rounded,
                      color: appState.firebaseReady
                          ? OttomanColors.emerald
                          : OttomanColors.warning,
                    ),
                    title: const Text('حالة الاتصال بـ Firebase'),
                    subtitle: Text(
                      appState.firebaseReady
                          ? 'متصل بـ Firebase Auth و Firestore و FCM'
                          : 'وضع المعاينة المحلي — اضغط لعرض خطوات الربط',
                    ),
                    trailing: const Icon(Icons.help_outline_rounded),
                    onTap: () => _showFirebaseSetupDialog(context),
                  ),
                  if (!appState.firebaseReady) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.swap_horiz_rounded,
                          color: OttomanColors.gold),
                      title: const Text('تبديل دور المعاينة (مالك / عضو)'),
                      subtitle: Text(
                        appState.isOwner
                            ? 'الحساب الحالي: مالك (ترى لوحة البلاغات)'
                            : 'الحساب الحالي: عضو عادي',
                      ),
                      onTap: appState.toggleDemoRole,
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text('عن تطبيق ${AppConfig.appName}'),
                subtitle: const Text(
                  'الإصدار ${AppConfig.versionLabel} • رمز الدولة الافتراضي +249 (السودان)',
                ),
              ),
            ),

            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () async {
                await appState.signOut();
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: OttomanColors.danger,
                side: const BorderSide(color: OttomanColors.danger),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('تسجيل الخروج'),
            ),
          ],
        );

        if (embedded) return content;
        return Scaffold(
          appBar: AppBar(title: const Text('الإعدادات')),
          body: content,
        );
      },
    );
  }
}
