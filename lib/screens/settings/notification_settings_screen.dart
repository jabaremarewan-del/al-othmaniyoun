import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/notification_service.dart';
import '../../theme/ottoman_theme.dart';
import '../../widgets/tone_picker_sheet.dart';

class NotificationSettingsScreen extends StatefulWidget {
  final AppState appState;

  const NotificationSettingsScreen({super.key, required this.appState});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _hasPermission = false;
  bool _ignoringBattery = false;
  int _channelCount = 0;

  NotificationService get _notif => widget.appState.notifications;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    await _notif.ensureChannels();
    final perm = await _notif.checkNotificationPermission();
    final battery = await _notif.isIgnoringBatteryOptimizations();
    final channels = await _notif.getChannelsInfo();
    if (!mounted) return;
    setState(() {
      _hasPermission = perm;
      _ignoringBattery = battery;
      _channelCount = channels.length;
    });
  }

  void _pickGlobalTone() {
    TonePickerSheet.show(
      context,
      title: 'نغمة الرسائل العامة',
      subtitle:
          'تُربط هذه النغمة تلقائياً بقناة Android Notification Channel ورسائل FCM في الخلفية',
      currentToneId: _notif.globalToneId,
      onSelected: (toneId) async {
        if (toneId == null) return;
        await widget.appState.updateGlobalTone(toneId);
        if (!mounted) return;
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم حفظ "${NotificationTone.byId(toneId).titleAr}" كنغمة عامة للرسائل',
            ),
          ),
        );
      },
    );
  }

  void _pickContactTone(ChatThread chat) {
    final targetId = chat.peerId ?? chat.id;
    final current = _notif.getContactToneOrGlobal(targetId);
    final hasCustom = _notif.getContactCustomTone(targetId) != null;

    TonePickerSheet.show(
      context,
      title: 'نغمة مخصصة: ${chat.title}',
      subtitle: 'تُحفظ محلياً وفي Firestore ليستخدمها FCM عند وصول رسالة منها',
      currentToneId: current,
      allowResetToDefault: hasCustom,
      contactId: targetId,
      onSelected: (toneId) async {
        await widget.appState.updateContactTone(targetId, toneId);
        if (!mounted) return;
        setState(() {});
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final globalTone = NotificationTone.byId(_notif.globalToneId);
    final chats = widget.appState.chats;

    return Scaffold(
      appBar: AppBar(
        title: const Text('النغمات والإشعارات'),
        actions: [
          IconButton(
            tooltip: 'تحديث حالة القنوات',
            onPressed: _refreshStatus,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Health card for Android background delivery
          Card(
            color: OttomanColors.emerald,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.verified_user_rounded, color: OttomanColors.gold),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'حالة قنوات إشعارات أندرويد و FCM',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _StatusRow(
                    label: 'إذن الإشعارات (Android 13+)',
                    ok: _hasPermission,
                    actionLabel: _hasPermission ? 'مفعّل' : 'تفعيل الآن',
                    onTap: () async {
                      await _notif.requestNotificationPermission();
                      await _refreshStatus();
                    },
                  ),
                  const SizedBox(height: 8),
                  _StatusRow(
                    label: 'تجاوز تحسين البطارية (للخلفية)',
                    ok: _ignoringBattery,
                    actionLabel: _ignoringBattery ? 'محمي' : 'السماح',
                    onTap: () async {
                      await _notif.requestIgnoreBatteryOptimizations();
                      Future.delayed(const Duration(seconds: 2), _refreshStatus);
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.layers_rounded,
                          color: OttomanColors.goldSoft, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'عدد القنوات المسجّلة في النظام: $_channelCount قناة',
                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),
          const Text(
            'نغمة الرسائل العامة',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: OttomanColors.gold.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.music_note_rounded, color: OttomanColors.emerald),
                  ),
                  title: Text(
                    globalTone.titleAr,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${globalTone.descriptionAr}\nالقناة: ${globalTone.channelId}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: _pickGlobalTone,
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _notif.previewTone(globalTone.id),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('سماع النغمة'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            await _notif.sendTestNotification(
                              title: 'العثمانيون - رسالة تجريبية',
                              body: 'تعمل قناة ${globalTone.channelId} بنجاح مع نغمة ${globalTone.titleAr}',
                              toneId: globalTone.id,
                            );
                          },
                          icon: const Icon(Icons.notifications_active_rounded, size: 18),
                          label: const Text('اختبار إشعار'),
                        ),
                      ),
                    ],
                  ),
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.tune_rounded, size: 20),
                  title: const Text('فتح إعدادات هذه القناة في نظام أندرويد'),
                  onTap: () => _notif.openChannelSettings(globalTone.channelId),
                ),
                SwitchListTile(
                  value: _notif.vibrationEnabled,
                  title: const Text('الاهتزاز مع الإشعارات'),
                  onChanged: (v) async {
                    await _notif.setVibrationEnabled(v);
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  value: _notif.headsUpEnabled,
                  title: const Text('إشعار منبثق أعلى الشاشة (Heads-up)'),
                  onChanged: (v) async {
                    await _notif.setHeadsUpEnabled(v);
                    setState(() {});
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          const Text(
            'نغمات مخصصة لكل شخص / محادثة',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text(
            'اضغط على أي شخص لاختيار نغمة فريدة تُميّز رسائله حتى والشاشة مغلقة.',
            style: TextStyle(fontSize: 12.5, color: OttomanColors.mutedText),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: chats.map((chat) {
                final targetId = chat.peerId ?? chat.id;
                final customId = _notif.getContactCustomTone(targetId);
                final effective = NotificationTone.byId(customId ?? globalTone.id);
                return Column(
                  children: [
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Color(chat.avatarColor),
                        child: Icon(
                          chat.isGroup ? Icons.groups_rounded : Icons.person_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        chat.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        customId != null
                            ? 'نغمة مخصصة: ${effective.titleAr}'
                            : 'افتراضية: ${effective.titleAr}',
                        style: TextStyle(
                          fontSize: 12,
                          color: customId != null
                              ? OttomanColors.emerald
                              : OttomanColors.mutedText,
                          fontWeight:
                              customId != null ? FontWeight.w700 : FontWeight.normal,
                        ),
                      ),
                      trailing: Icon(
                        customId != null
                            ? Icons.notifications_active_rounded
                            : Icons.music_note_outlined,
                        color: customId != null
                            ? OttomanColors.gold
                            : OttomanColors.mutedText,
                      ),
                      onTap: () => _pickContactTone(chat),
                    ),
                    if (chat != chats.last) const Divider(height: 1),
                  ],
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 18),
          const Text(
            'قنوات الإدارة والمالك',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.shield_rounded, color: OttomanColors.danger),
                  title: const Text('قناة بلاغات المالك'),
                  subtitle: const Text('ch_reports_owner • تنبيه سلطاني'),
                  trailing: TextButton(
                    onPressed: () => _notif.sendTestNotification(
                      title: 'بلاغ جديد - العثمانيون',
                      body: 'اختبار قناة البلاغات العاجلة للمالك',
                      toneId: 'tone_royal_alert',
                      channelId: AppConfig.reportsChannelId,
                    ),
                    child: const Text('اختبار'),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.campaign_rounded, color: OttomanColors.gold),
                  title: const Text('قناة إعلانات العثمانيون'),
                  subtitle: const Text('ch_announcements • جرس الهلال'),
                  trailing: TextButton(
                    onPressed: () => _notif.sendTestNotification(
                      title: 'إعلان رسمي - العثمانيون',
                      body: 'اختبار قناة الإعلانات العامة لجميع المستخدمين',
                      toneId: 'tone_crescent_bell',
                      channelId: AppConfig.announcementsChannelId,
                    ),
                    child: const Text('اختبار'),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          Card(
            color: OttomanColors.emerald.withValues(alpha: 0.06),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.bolt_rounded, color: OttomanColors.emerald),
                      SizedBox(width: 6),
                      Text(
                        'كيف تعمل النغمة والتطبيق مغلق تماماً؟',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  Text(
                    '1) يُنشئ التطبيق 8 قنوات أندرويد عالية الأهمية لحظة التشغيل داخل AlOthmaniyounApp.onCreate().\n'
                    '2) جميع ملفات الصوت محزمة داخل res/raw ومحمية بملف keep.xml حتى لا تُحذف أثناء بناء الـ APK.\n'
                    '3) عند إرسال رسالة عبر Cloud Function مع android.notification.channel_id، يشغّل نظام أندرويد النغمة المخصصة فوراً حتى لو كان التطبيق مغلقاً تماماً في الخلفية.',
                    style: TextStyle(fontSize: 12.5, height: 1.55),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _notif.openAppNotificationSettings,
            icon: const Icon(Icons.settings_applications_rounded),
            label: const Text('فتح إعدادات إشعارات التطبيق في النظام'),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final bool ok;
  final String actionLabel;
  final VoidCallback onTap;

  const _StatusRow({
    required this.label,
    required this.ok,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          ok ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
          color: ok ? const Color(0xFF7AE5B5) : OttomanColors.gold,
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            backgroundColor: ok
                ? Colors.white.withValues(alpha: 0.14)
                : OttomanColors.gold,
            foregroundColor: ok ? Colors.white : OttomanColors.emeraldDark,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            minimumSize: Size.zero,
          ),
          child: Text(
            actionLabel,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ),
      ],
    );
  }
}
