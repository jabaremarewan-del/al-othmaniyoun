import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/models.dart';

final FlutterLocalNotificationsPlugin _bgNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

/// معالج رسائل Firebase Cloud Messaging في الخلفية أو عندما يكون التطبيق مغلقاً تماماً.
/// يُستدعى في Isolate مستقل، ويستخدم قنوات أندرويد المُنشأة مسبقاً في AlOthmaniyounApp.onCreate()
/// لضمان تشغيل النغمة المخصصة لكل مرسل أو النغمة العامة حتى عند إغلاق التطبيق بالكامل.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}

  final data = message.data;
  final type = data['type'] ?? 'message';
  final senderId = data['senderId'];
  final title = message.notification?.title ?? data['title'] ?? 'العثمانيون';
  final body = message.notification?.body ?? data['body'] ?? 'لديك رسالة جديدة';

  // إذا أرسل الخادم حمولة notification فسيعرضها نظام أندرويد تلقائياً عبر channel_id
  // لذلك نتجنب التكرار، ونعرضها هنا فقط للرسائل من نوع data-only.
  if (message.notification != null) return;

  final prefs = await SharedPreferences.getInstance();
  final resolvedToneId = NotificationService.resolveToneFromPrefs(prefs, senderId);
  final tone = NotificationTone.byId(resolvedToneId);

  final channelId = switch (type) {
    'report' => AppConfig.reportsChannelId,
    'announcement' => AppConfig.announcementsChannelId,
    _ => data['channelId']?.isNotEmpty == true ? data['channelId']! : tone.channelId,
  };

  const androidInit = AndroidInitializationSettings('ic_stat_ottoman');
  await _bgNotificationsPlugin.initialize(
    settings: const InitializationSettings(android: androidInit),
  );

  final androidDetails = AndroidNotificationDetails(
    channelId,
    type == 'report'
        ? 'بلاغات المالك'
        : type == 'announcement'
            ? 'إعلانات العثمانيون'
            : 'رسائل - ${tone.titleAr}',
    importance: tone.isSilent && type == 'message' ? Importance.low : Importance.high,
    priority: tone.isSilent && type == 'message' ? Priority.low : Priority.high,
    icon: 'ic_stat_ottoman',
    color: const Color(0xFFD4AF37),
    playSound: !tone.isSilent || type != 'message',
    sound: (!tone.isSilent && !tone.isSystemDefault && type == 'message')
        ? RawResourceAndroidNotificationSound(tone.id)
        : type == 'report'
            ? const RawResourceAndroidNotificationSound('tone_royal_alert')
            : type == 'announcement'
                ? const RawResourceAndroidNotificationSound('tone_crescent_bell')
                : null,
  );

  await _bgNotificationsPlugin.show(
    id: DateTime.now().millisecondsSinceEpoch % 1000000,
    title: title,
    body: body,
    notificationDetails: NotificationDetails(android: androidDetails),
    payload: data['chatId'] ?? senderId,
  );
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String keyGlobalTone = 'tone_global_default';
  static const String keyContactPrefix = 'tone_contact_';
  static const String keyVibration = 'notif_vibration_enabled';
  static const String keyHeadsUp = 'notif_headsup_enabled';

  static const MethodChannel _channel =
      MethodChannel(AppConfig.notificationMethodChannel);

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  final StreamController<String> _openedChatController =
      StreamController<String>.broadcast();
  Stream<String> get onNotificationChatOpened => _openedChatController.stream;

  SharedPreferences? _prefs;
  bool _initialized = false;
  String? _fcmToken;

  String? get fcmToken => _fcmToken;

  String get globalToneId {
    final val = _prefs?.getString(keyGlobalTone);
    return NotificationTone.byId(val).id;
  }

  bool get vibrationEnabled => _prefs?.getBool(keyVibration) ?? true;
  bool get headsUpEnabled => _prefs?.getBool(keyHeadsUp) ?? true;

  static String resolveToneFromPrefs(SharedPreferences prefs, String? senderId) {
    if (senderId != null && senderId.isNotEmpty) {
      final custom = prefs.getString('$keyContactPrefix$senderId');
      if (custom != null && NotificationTone.catalog.any((t) => t.id == custom)) {
        return custom;
      }
    }
    final global = prefs.getString(keyGlobalTone);
    return NotificationTone.byId(global).id;
  }

  Future<void> initialize({required bool firebaseReady}) async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();

    // 1. Ensure native Android Notification Channels exist immediately
    await ensureChannels();

    // 2. Initialize flutter_local_notifications for foreground display
    const androidInit = AndroidInitializationSettings('ic_stat_ottoman');
    await _localNotifications.initialize(
      settings: const InitializationSettings(android: androidInit),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          _openedChatController.add(payload);
        }
      },
    );

    // 3. Configure Firebase Cloud Messaging if configured
    if (firebaseReady) {
      try {
        final messaging = FirebaseMessaging.instance;
        await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
          provisional: false,
        );
        await messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );

        _fcmToken = await messaging.getToken();

        FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
          await showForegroundRemoteMessage(message);
        });

        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
          final chatId = message.data['chatId'] ?? message.data['senderId'];
          if (chatId != null && chatId.toString().isNotEmpty) {
            _openedChatController.add(chatId.toString());
          }
        });

        final initialMessage = await messaging.getInitialMessage();
        if (initialMessage != null) {
          final chatId =
              initialMessage.data['chatId'] ?? initialMessage.data['senderId'];
          if (chatId != null && chatId.toString().isNotEmpty) {
            Future.delayed(
              const Duration(milliseconds: 600),
              () => _openedChatController.add(chatId.toString()),
            );
          }
        }
      } catch (e) {
        debugPrint('FCM setup note: $e');
      }
    }

    _initialized = true;
  }

  Future<void> showForegroundRemoteMessage(RemoteMessage message) async {
    final data = message.data;
    final type = data['type'] ?? 'message';
    final senderId = data['senderId'];
    final title = message.notification?.title ?? data['title'] ?? 'العثمانيون';
    final body = message.notification?.body ?? data['body'] ?? 'لديك رسالة جديدة';
    final toneId = senderId != null ? getContactToneOrGlobal(senderId) : globalToneId;
    final channelOverride = switch (type) {
      'report' => AppConfig.reportsChannelId,
      'announcement' => AppConfig.announcementsChannelId,
      _ => null,
    };

    await sendTestNotification(
      title: title,
      body: body,
      toneId: toneId,
      senderId: data['chatId'] ?? senderId,
      channelId: channelOverride,
    );
  }

  String? getContactCustomTone(String contactId) {
    final val = _prefs?.getString('$keyContactPrefix$contactId');
    if (val == null || val.isEmpty) return null;
    if (!NotificationTone.catalog.any((t) => t.id == val)) return null;
    return val;
  }

  String getContactToneOrGlobal(String contactId) {
    return getContactCustomTone(contactId) ?? globalToneId;
  }

  Map<String, String> getAllCustomContactTones() {
    final prefs = _prefs;
    if (prefs == null) return {};
    final map = <String, String>{};
    for (final key in prefs.getKeys()) {
      if (key.startsWith(keyContactPrefix)) {
        final id = key.substring(keyContactPrefix.length);
        final val = prefs.getString(key);
        if (val != null && val.isNotEmpty) {
          map[id] = val;
        }
      }
    }
    return map;
  }

  Future<void> setGlobalTone(String toneId) async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setString(keyGlobalTone, toneId);
  }

  Future<void> setContactTone(String contactId, String? toneId) async {
    _prefs ??= await SharedPreferences.getInstance();
    final key = '$keyContactPrefix$contactId';
    if (toneId == null || toneId.isEmpty) {
      await _prefs!.remove(key);
    } else {
      await _prefs!.setString(key, toneId);
    }
  }

  Future<void> setVibrationEnabled(bool value) async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setBool(keyVibration, value);
  }

  Future<void> setHeadsUpEnabled(bool value) async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setBool(keyHeadsUp, value);
  }

  // ---- Native Kotlin MethodChannel bridges ----

  Future<void> ensureChannels() async {
    try {
      await _channel.invokeMethod('ensureChannels');
    } catch (e) {
      debugPrint('ensureChannels error: $e');
    }
  }

  Future<void> previewTone(String toneId) async {
    try {
      await _channel.invokeMethod('previewTone', {'toneId': toneId});
    } catch (e) {
      debugPrint('previewTone error: $e');
    }
  }

  Future<void> stopPreview() async {
    try {
      await _channel.invokeMethod('stopPreview');
    } catch (_) {}
  }

  Future<void> sendTestNotification({
    required String title,
    required String body,
    required String toneId,
    String? senderId,
    String? channelId,
  }) async {
    try {
      await _channel.invokeMethod('sendTestNotification', {
        'title': title,
        'body': body,
        'toneId': toneId,
        'senderId': senderId,
        'channelId': channelId,
      });
    } catch (e) {
      debugPrint('sendTestNotification error: $e');
    }
  }

  Future<void> openChannelSettings(String channelId) async {
    try {
      await _channel.invokeMethod('openChannelSettings', {'channelId': channelId});
    } catch (_) {}
  }

  Future<void> openAppNotificationSettings() async {
    try {
      await _channel.invokeMethod('openAppNotificationSettings');
    } catch (_) {}
  }

  Future<bool> checkNotificationPermission() async {
    try {
      final res = await _channel.invokeMethod<bool>('checkNotificationPermission');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestNotificationPermission() async {
    try {
      final res = await _channel.invokeMethod<bool>('requestNotificationPermission');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isIgnoringBatteryOptimizations() async {
    try {
      final res =
          await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestIgnoreBatteryOptimizations() async {
    try {
      await _channel.invokeMethod('requestIgnoreBatteryOptimizations');
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> getChannelsInfo() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('getChannelsInfo');
      if (raw == null) return [];
      return raw
          .whereType<Map>()
          .map((e) => e.map((k, v) => MapEntry(k.toString(), v)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  void dispose() {
    _openedChatController.close();
  }
}
