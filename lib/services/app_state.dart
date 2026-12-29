import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import 'notification_service.dart';

class AppState extends ChangeNotifier {
  final bool firebaseReady;
  final NotificationService notifications = NotificationService.instance;

  AppState({required this.firebaseReady});

  static const String _keyThemeDark = 'app_theme_dark';
  static const String _keyDemoLoggedIn = 'demo_logged_in';
  static const String _keyDemoPhone = 'demo_phone';
  static const String _keyDemoName = 'demo_name';

  SharedPreferences? _prefs;
  bool _isDarkMode = false;
  bool _isLoading = true;
  bool _isSendingOtp = false;
  bool _isVerifyingOtp = false;
  String? _authError;
  String? _verificationId;
  int? _resendToken;
  String _pendingPhone = '';
  bool _autoVerifiedThisSession = false;

  // Owner App Controls
  bool _registrationOpen = true;
  bool _maintenanceMode = false;
  String _maintenanceMessage = 'التطبيق في صيانة سريعة، نعود قريباً.';

  // Logged-in state
  AppUser? _currentUser;
  bool _needsProfileSetup = false;

  // Data collections
  final List<AppUser> _users = [];
  final List<ChatThread> _chats = [];
  final Map<String, List<ChatMessage>> _messagesByChat = {};
  final List<ReportItem> _reports = [];
  final List<AnnouncementItem> _announcements = [];
  final List<StatusStory> _statuses = [];
  final Set<String> _mutedChats = {};
  final Set<String> _blockedUsers = {};

  // Subscriptions
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _chatsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _usersSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _reportsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _announceSub;
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
      _msgSubs = {};

  // Getters
  bool get isDarkMode => _isDarkMode;
  bool get isLoading => _isLoading;
  bool get isSendingOtp => _isSendingOtp;
  bool get isVerifyingOtp => _isVerifyingOtp;
  String? get authError => _authError;
  String get pendingPhone => _pendingPhone;
  bool get needsProfileSetup => _needsProfileSetup;
  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isOwner => _currentUser?.isOwner == true;
  bool get registrationOpen => _registrationOpen;
  bool get maintenanceMode => _maintenanceMode;
  String get maintenanceMessage => _maintenanceMessage;

  List<AppUser> get users => List.unmodifiable(_users);
  List<ChatThread> get chats {
    final sorted = List<ChatThread>.from(_chats)
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return b.lastMessageAt.compareTo(a.lastMessageAt);
      });
    return sorted;
  }

  List<ReportItem> get reports {
    final sorted = List<ReportItem>.from(_reports)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  int get openReportsCount => _reports.where((r) => r.status == 'open').length;
  List<AnnouncementItem> get announcements => List.unmodifiable(_announcements);
  List<StatusStory> get statuses => List.unmodifiable(_statuses);
  bool isChatMuted(String chatId) => _mutedChats.contains(chatId);
  bool isUserBlocked(String uid) => _blockedUsers.contains(uid);

  List<ChatMessage> messagesForChat(String chatId) {
    final list = _messagesByChat[chatId] ?? [];
    return List<ChatMessage>.from(list)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _isDarkMode = _prefs?.getBool(_keyThemeDark) ?? false;

    if (firebaseReady) {
      await _initFirebaseAuthListener();
    } else {
      _seedDemoData();
      final loggedIn = _prefs?.getBool(_keyDemoLoggedIn) ?? false;
      if (loggedIn) {
        final phone = _prefs?.getString(_keyDemoPhone) ?? '+249127558891';
        final name = _prefs?.getString(_keyDemoName) ?? 'أبو بكر العثماني';
        _currentUser = AppUser(
          uid: 'demo_owner',
          phone: phone,
          name: name,
          bio: 'مالك ومؤسس تطبيق العثمانيون',
          role: 'owner',
          isVerified: true,
          isOnline: true,
          globalToneId: notifications.globalToneId,
          lastSeen: DateTime.now(),
        );
      }
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleDarkMode() async {
    _isDarkMode = !_isDarkMode;
    await _prefs?.setBool(_keyThemeDark, _isDarkMode);
    notifyListeners();
  }

  // ===========================================================================
  // AUTH: Firebase Phone Auth (+249 default, 6-digit OTP) + Preview Fallback
  // ===========================================================================

  Future<void> _initFirebaseAuthListener() async {
    _authSub = FirebaseAuth.instance.authStateChanges().listen((fbUser) async {
      if (fbUser == null) {
        _cancelDataListeners();
        _currentUser = null;
        _needsProfileSetup = false;
        _isLoading = false;
        notifyListeners();
        return;
      }

      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(fbUser.uid)
            .get();

        if (!doc.exists) {
          final authEmail = fbUser.email ?? '';
          final derivedPhone = fbUser.phoneNumber ??
              (_pendingPhone.isNotEmpty
                  ? _pendingPhone
                  : (authEmail.endsWith('@phone.alothmaniyoun.app')
                      ? '+${authEmail.split('@').first}'
                      : ''));
          final role = AppConfig.isOwnerPhone(derivedPhone) ? 'owner' : 'member';
          _currentUser = AppUser(
            uid: fbUser.uid,
            phone: derivedPhone,
            name: role == 'owner' ? 'مالك العثمانيون' : 'مستخدم جديد',
            role: role,
            isVerified: role == 'owner',
            isOnline: true,
            globalToneId: notifications.globalToneId,
            fcmToken: notifications.fcmToken,
            lastSeen: DateTime.now(),
          );
          _needsProfileSetup = true;
        } else {
          final data = doc.data()!;
          final phone = (data['phone'] ?? fbUser.phoneNumber ?? '').toString();
          var user = AppUser.fromMap(data);
          if (AppConfig.isOwnerPhone(phone) && !user.isOwner) {
            user = user.copyWith(role: 'owner', isVerified: true);
            await doc.reference.update({'role': 'owner', 'isVerified': true});
          }
          _currentUser = user.copyWith(isOnline: true);
          _needsProfileSetup = false;
          await _syncFcmAndPresence();
          _startFirestoreListeners();
        }
      } catch (e) {
        debugPrint('Auth profile fetch error: $e');
      }

      _isLoading = false;
      notifyListeners();
    });
  }

  Future<bool> sendOtpCode(String fullPhone, {bool isResend = false}) async {
    _authError = null;
    _pendingPhone = fullPhone.replaceAll(RegExp(r'\s+|-'), '');
    _isSendingOtp = true;
    _autoVerifiedThisSession = false;
    notifyListeners();

    if (!firebaseReady) {
      await Future.delayed(const Duration(milliseconds: 650));
      _verificationId = 'demo_verification_id';
      _isSendingOtp = false;
      notifyListeners();
      return true;
    }

    final completer = Completer<bool>();
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: _pendingPhone,
        timeout: const Duration(seconds: 60),
        forceResendingToken: isResend ? _resendToken : null,
        verificationCompleted: (PhoneAuthCredential credential) async {
          _autoVerifiedThisSession = true;
          try {
            await FirebaseAuth.instance.signInWithCredential(credential);
          } catch (e) {
            _authError = 'تعذر إكمال التحقق التلقائي: $e';
          }
          _isSendingOtp = false;
          notifyListeners();
          if (!completer.isCompleted) completer.complete(true);
        },
        verificationFailed: (FirebaseAuthException e) {
          _authError = _mapFirebaseAuthError(e);
          _isSendingOtp = false;
          notifyListeners();
          if (!completer.isCompleted) completer.complete(false);
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken;
          _isSendingOtp = false;
          notifyListeners();
          if (!completer.isCompleted) completer.complete(true);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      _authError = 'حدث خطأ أثناء إرسال رمز التحقق: $e';
      _isSendingOtp = false;
      notifyListeners();
      if (!completer.isCompleted) completer.complete(false);
    }

    return completer.future;
  }

  Future<bool> verifyOtpCode(String smsCode) async {
    if (_autoVerifiedThisSession && _currentUser != null) return true;
    _authError = null;
    _isVerifyingOtp = true;
    notifyListeners();

    if (smsCode.trim().length != 6) {
      _authError = 'أدخل رمز التحقق المكون من 6 أرقام';
      _isVerifyingOtp = false;
      notifyListeners();
      return false;
    }

    if (!firebaseReady) {
      await Future.delayed(const Duration(milliseconds: 550));
      // Preview mode defaults to owner so user can test Reports & Owner Dashboard immediately
      const isOwnerNum = true;
      _currentUser = AppUser(
        uid: 'demo_owner',
        phone: _pendingPhone.isEmpty ? '+249127558891' : _pendingPhone,
        name: 'أبو بكر العثماني',
        bio: 'مالك ومؤسس تطبيق العثمانيون',
        role: 'owner',
        isVerified: isOwnerNum,
        isOnline: true,
        globalToneId: notifications.globalToneId,
        lastSeen: DateTime.now(),
      );
      _needsProfileSetup = true;
      _isVerifyingOtp = false;
      notifyListeners();
      return true;
    }

    try {
      if (_verificationId == null) {
        _authError = 'انتهت جلسة التحقق، أعد إرسال الرمز';
        _isVerifyingOtp = false;
        notifyListeners();
        return false;
      }
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode.trim(),
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
      _isVerifyingOtp = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _authError = _mapFirebaseAuthError(e);
      _isVerifyingOtp = false;
      notifyListeners();
      return false;
    } catch (e) {
      _authError = 'فشل التحقق من الرمز، حاول مجدداً';
      _isVerifyingOtp = false;
      notifyListeners();
      return false;
    }
  }

  /// تحويل رقم الهاتف إلى بريد داخلي لاستخدام تسجيل Firebase المجاني (Spark Plan)
  /// بدون الحاجة لبطاقة بنكية أو رسوم رسائل SMS.
  static String phoneToAuthEmail(String fullPhone) {
    final digits = fullPhone.replaceAll(RegExp(r'\D'), '');
    return '$digits@phone.alothmaniyoun.app';
  }

  Future<bool> signInWithPhoneAndPassword({
    required String fullPhone,
    required String password,
    required bool isRegister,
  }) async {
    final normalized = fullPhone.replaceAll(RegExp(r'\s+|-'), '');
    _pendingPhone = normalized;
    return signInWithEmailAndPassword(
      email: phoneToAuthEmail(normalized),
      password: password,
      fullPhone: normalized,
      isRegister: isRegister,
    );
  }

  Future<bool> signInWithEmailAndPassword({
    required String email,
    required String password,
    String? fullPhone,
    required bool isRegister,
  }) async {
    _authError = null;
    if (fullPhone != null && fullPhone.trim().isNotEmpty) {
      _pendingPhone = fullPhone.replaceAll(RegExp(r'\s+|-'), '');
    }
    _isVerifyingOtp = true;
    notifyListeners();

    final trimmedEmail = email.trim().toLowerCase();
    if (password.length < 6) {
      _authError = 'كلمة المرور يجب أن تكون 6 أحرف أو أرقام على الأقل.';
      _isVerifyingOtp = false;
      notifyListeners();
      return false;
    }

    if (!firebaseReady) {
      await Future.delayed(const Duration(milliseconds: 500));
      final resolvedPhone =
          _pendingPhone.isNotEmpty ? _pendingPhone : '+249127558891';
      _currentUser = AppUser(
        uid: 'demo_owner',
        phone: resolvedPhone,
        name: 'أبو بكر العثماني',
        bio: 'مالك ومؤسس تطبيق العثمانيون',
        role: 'owner',
        isVerified: true,
        isOnline: true,
        globalToneId: notifications.globalToneId,
        lastSeen: DateTime.now(),
      );
      _needsProfileSetup = isRegister;
      if (!isRegister) {
        await _prefs?.setBool(_keyDemoLoggedIn, true);
        await _prefs?.setString(_keyDemoPhone, resolvedPhone);
      }
      _isVerifyingOtp = false;
      notifyListeners();
      return true;
    }

    try {
      if (isRegister) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: trimmedEmail,
          password: password,
        );
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: trimmedEmail,
          password: password,
        );
      }
      _isVerifyingOtp = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _authError = _mapFirebaseAuthError(e);
      _isVerifyingOtp = false;
      notifyListeners();
      return false;
    } catch (_) {
      _authError = 'حدث خطأ أثناء تسجيل الدخول، حاول مرة أخرى.';
      _isVerifyingOtp = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    _authError = null;
    if (!firebaseReady) {
      await Future.delayed(const Duration(milliseconds: 350));
      return true;
    }
    try {
      await FirebaseAuth.instance
          .sendPasswordResetEmail(email: email.trim().toLowerCase());
      return true;
    } on FirebaseAuthException catch (e) {
      _authError = _mapFirebaseAuthError(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> completeProfile({
    required String name,
    required String bio,
    required int avatarColor,
  }) async {
    final user = _currentUser;
    if (user == null) return;
    final updated = user.copyWith(
      name: name.trim(),
      bio: bio.trim().isEmpty ? 'متاح على تطبيق العثمانيون' : bio.trim(),
      avatarColor: avatarColor,
      isOnline: true,
      globalToneId: notifications.globalToneId,
      fcmToken: notifications.fcmToken,
      lastSeen: DateTime.now(),
    );
    _currentUser = updated;
    _needsProfileSetup = false;

    if (firebaseReady) {
      final ref = FirebaseFirestore.instance.collection('users').doc(updated.uid);
      try {
        await ref.set(updated.toMap(), SetOptions(merge: true));
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied') {
          // If Firestore rules lock client creation to role: 'member', create cleanly as member
          // and the owner can flip role -> 'owner' once in Firebase Console.
          final safeUser = updated.copyWith(role: 'member', isVerified: false);
          _currentUser = safeUser;
          await ref.set(safeUser.toMap(), SetOptions(merge: true));
        } else {
          rethrow;
        }
      }
      await _syncFcmAndPresence();
      _startFirestoreListeners();
    } else {
      await _prefs?.setBool(_keyDemoLoggedIn, true);
      await _prefs?.setString(_keyDemoPhone, updated.phone);
      await _prefs?.setString(_keyDemoName, updated.name);
      final idx = _users.indexWhere((u) => u.uid == updated.uid);
      if (idx >= 0) {
        _users[idx] = updated;
      } else {
        _users.insert(0, updated);
      }
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    if (firebaseReady) {
      final uid = _currentUser?.uid;
      if (uid != null) {
        try {
          await FirebaseFirestore.instance.collection('users').doc(uid).update({
            'isOnline': false,
            'lastSeen': Timestamp.fromDate(DateTime.now()),
          });
        } catch (_) {}
      }
      await FirebaseAuth.instance.signOut();
    } else {
      await _prefs?.setBool(_keyDemoLoggedIn, false);
      _currentUser = null;
      _needsProfileSetup = false;
      notifyListeners();
    }
  }

  /// تبديل الدور في وضع المعاينة فقط لاختبار شاشة المالك والمستخدم العادي
  void toggleDemoRole() {
    if (firebaseReady || _currentUser == null) return;
    final nextRole = _currentUser!.isOwner ? 'member' : 'owner';
    _currentUser = _currentUser!.copyWith(role: nextRole);
    notifyListeners();
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'هذا الرقم أو البريد مسجّل مسبقاً، اختر تسجيل الدخول.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'رقم الهاتف/البريد أو كلمة المرور غير صحيحة.';
      case 'weak-password':
        return 'كلمة المرور ضعيفة، استخدم 6 أحرف أو أرقام على الأقل.';
      case 'invalid-email':
        return 'صيغة البريد الإلكتروني غير صحيحة.';
      case 'operation-not-allowed':
        return 'فعّل خيار Email/Password من إعدادات Authentication في Firebase.';
      case 'invalid-phone-number':
        return 'رقم الهاتف غير صحيح، تأكد من رمز الدولة والرقم.';
      case 'invalid-verification-code':
        return 'رمز التحقق غير صحيح، تأكد من الـ 6 أرقام.';
      case 'session-expired':
        return 'انتهت صلاحية الرمز، اضغط إعادة الإرسال.';
      case 'too-many-requests':
        return 'محاولات كثيرة جداً، انتظر قليلاً ثم حاول مجدداً.';
      case 'quota-exceeded':
        return 'تم تجاوز حد رسائل SMS مؤقتاً في مشروع Firebase.';
      case 'network-request-failed':
        return 'تحقق من اتصالك بالإنترنت وحاول مجدداً.';
      default:
        return e.message ?? 'حدث خطأ في تسجيل الدخول.';
    }
  }

  // ===========================================================================
  // FIRESTORE REAL-TIME SYNC
  // ===========================================================================

  Future<void> _syncFcmAndPresence() async {
    final user = _currentUser;
    if (!firebaseReady || user == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'isOnline': true,
        'lastSeen': Timestamp.fromDate(DateTime.now()),
        'globalToneId': notifications.globalToneId,
        if (notifications.fcmToken != null) 'fcmToken': notifications.fcmToken,
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  void _startFirestoreListeners() {
    final uid = _currentUser?.uid;
    if (!firebaseReady || uid == null) return;
    _cancelDataListeners();

    _chatsSub = FirebaseFirestore.instance
        .collection('chats')
        .where('participants', arrayContains: uid)
        .snapshots()
        .listen((snap) {
      _chats
        ..clear()
        ..addAll(snap.docs
            .map((d) => ChatThread.fromMap({...d.data(), 'id': d.id}, currentUid: uid)));
      notifyListeners();
    });

    _usersSub = FirebaseFirestore.instance
        .collection('users')
        .snapshots()
        .listen((snap) {
      _users
        ..clear()
        ..addAll(snap.docs.map((d) => AppUser.fromMap({...d.data(), 'uid': d.id})));
      notifyListeners();
    });

    _reportsSub = FirebaseFirestore.instance
        .collection('reports')
        .snapshots()
        .listen((snap) {
      _reports
        ..clear()
        ..addAll(
            snap.docs.map((d) => ReportItem.fromMap({...d.data(), 'id': d.id})));
      notifyListeners();
    });

    _announceSub = FirebaseFirestore.instance
        .collection('announcements')
        .orderBy('createdAt', descending: true)
        .limit(10)
        .snapshots()
        .listen((snap) {
      _announcements
        ..clear()
        ..addAll(snap.docs
            .map((d) => AnnouncementItem.fromMap({...d.data(), 'id': d.id})));
      notifyListeners();
    });
  }

  void watchChatMessages(String chatId) {
    if (!firebaseReady || _msgSubs.containsKey(chatId)) return;
    _msgSubs[chatId] = FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .listen((snap) {
      _messagesByChat[chatId] = snap.docs
          .map((d) => ChatMessage.fromMap({...d.data(), 'id': d.id}))
          .toList();
      notifyListeners();
    });
  }

  void _cancelDataListeners() {
    _chatsSub?.cancel();
    _usersSub?.cancel();
    _reportsSub?.cancel();
    _announceSub?.cancel();
    for (final s in _msgSubs.values) {
      s.cancel();
    }
    _msgSubs.clear();
  }

  // ===========================================================================
  // MESSAGING
  // ===========================================================================

  Future<ChatThread> startOrOpenChatWithPhone({
    required String fullPhone,
    String? displayName,
  }) async {
    final normalized = fullPhone.replaceAll(RegExp(r'\s+|-'), '');
    final existing = _chats.where((c) => !c.isGroup && c.peerPhone == normalized).toList();
    if (existing.isNotEmpty) return existing.first;

    final peerUser = _users.where((u) => u.phone == normalized).toList();
    final peerId = peerUser.isNotEmpty
        ? peerUser.first.uid
        : 'peer_${normalized.replaceAll('+', '')}';
    final title = peerUser.isNotEmpty
        ? peerUser.first.name
        : (displayName?.trim().isNotEmpty == true ? displayName!.trim() : normalized);

    final me = _currentUser!;
    final ids = [me.uid, peerId]..sort();
    final chatId = 'dm_${ids.join('_')}';
    final thread = ChatThread(
      id: chatId,
      isGroup: false,
      title: title,
      peerId: peerId,
      peerPhone: normalized,
      participants: ids,
      lastMessage: 'ابدأ المحادثة الآن',
      lastMessageAt: DateTime.now(),
      lastSenderId: me.uid,
      avatarColor: peerUser.isNotEmpty ? peerUser.first.avatarColor : 0xFF177A5D,
    );

    if (firebaseReady) {
      await FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .set(thread.toMap(), SetOptions(merge: true));
    } else {
      _chats.insert(0, thread);
      _messagesByChat.putIfAbsent(chatId, () => []);
      notifyListeners();
    }
    return thread;
  }

  Future<ChatThread> createGroupChat({
    required String title,
    required List<String> memberIds,
  }) async {
    final me = _currentUser!;
    final chatId = 'grp_${DateTime.now().millisecondsSinceEpoch}';
    final participants = {me.uid, ...memberIds}.toList();
    final thread = ChatThread(
      id: chatId,
      isGroup: true,
      title: title.trim(),
      participants: participants,
      lastMessage: 'تم إنشاء المجموعة بواسطة ${me.name}',
      lastMessageAt: DateTime.now(),
      lastSenderId: me.uid,
      avatarColor: 0xFF0B4635,
    );

    if (firebaseReady) {
      await FirebaseFirestore.instance.collection('chats').doc(chatId).set(thread.toMap());
    } else {
      _chats.insert(0, thread);
      _messagesByChat[chatId] = [
        ChatMessage(
          id: 'm_sys_${DateTime.now().millisecondsSinceEpoch}',
          chatId: chatId,
          senderId: me.uid,
          senderName: me.name,
          text: 'مرحباً بالجميع في مجموعة ${thread.title} 🌿',
          createdAt: DateTime.now(),
          status: 'read',
        ),
      ];
      notifyListeners();
    }
    return thread;
  }

  Future<void> sendMessage({
    required String chatId,
    required String text,
    ChatMessage? replyTo,
  }) async {
    final me = _currentUser;
    if (me == null || text.trim().isEmpty) return;

    final msgId = 'msg_${DateTime.now().millisecondsSinceEpoch}';
    final msg = ChatMessage(
      id: msgId,
      chatId: chatId,
      senderId: me.uid,
      senderName: me.name,
      text: text.trim(),
      createdAt: DateTime.now(),
      status: firebaseReady ? 'sent' : 'read',
      replyToText: replyTo?.text,
      replyToSender: replyTo?.senderName,
    );

    if (firebaseReady) {
      final chatRef = FirebaseFirestore.instance.collection('chats').doc(chatId);
      await chatRef.collection('messages').doc(msgId).set(msg.toMap());
      await chatRef.update({
        'lastMessage': msg.text,
        'lastMessageAt': Timestamp.fromDate(msg.createdAt),
        'lastSenderId': me.uid,
      });
    } else {
      _messagesByChat.putIfAbsent(chatId, () => []).add(msg);
      final idx = _chats.indexWhere((c) => c.id == chatId);
      if (idx >= 0) {
        _chats[idx] = _chats[idx].copyWith(
          lastMessage: msg.text,
          lastMessageAt: msg.createdAt,
          lastSenderId: me.uid,
          unreadCount: 0,
        );
      }
      notifyListeners();
    }
  }

  void markChatRead(String chatId) {
    final idx = _chats.indexWhere((c) => c.id == chatId);
    if (idx >= 0 && _chats[idx].unreadCount > 0) {
      _chats[idx] = _chats[idx].copyWith(unreadCount: 0);
      notifyListeners();
    }
  }

  Future<void> toggleReaction(String chatId, String messageId, String emoji) async {
    final me = _currentUser;
    if (me == null) return;
    final list = _messagesByChat[chatId];
    if (list == null) return;
    final idx = list.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;

    final updatedReactions = Map<String, String>.from(list[idx].reactions);
    if (updatedReactions[me.uid] == emoji) {
      updatedReactions.remove(me.uid);
    } else {
      updatedReactions[me.uid] = emoji;
    }

    if (firebaseReady) {
      await FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({'reactions': updatedReactions});
    } else {
      list[idx] = list[idx].copyWith(reactions: updatedReactions);
      notifyListeners();
    }
  }

  Future<void> deleteMessage(String chatId, String messageId) async {
    if (firebaseReady) {
      await FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({'isDeleted': true, 'text': 'تم حذف هذه الرسالة'});
    } else {
      final list = _messagesByChat[chatId];
      if (list != null) {
        final idx = list.indexWhere((m) => m.id == messageId);
        if (idx >= 0) {
          list[idx] = list[idx].copyWith(
            isDeleted: true,
            text: 'تم حذف هذه الرسالة',
          );
          notifyListeners();
        }
      }
    }
  }

  void toggleMuteChat(String chatId) {
    if (_mutedChats.contains(chatId)) {
      _mutedChats.remove(chatId);
    } else {
      _mutedChats.add(chatId);
    }
    notifyListeners();
  }

  void toggleBlockUser(String uid) {
    if (_blockedUsers.contains(uid)) {
      _blockedUsers.remove(uid);
    } else {
      _blockedUsers.add(uid);
    }
    notifyListeners();
  }

  // ===========================================================================
  // NOTIFICATION TONE PREFERENCES (Synced locally + Firestore for FCM!)
  // ===========================================================================

  Future<void> updateGlobalTone(String toneId) async {
    await notifications.setGlobalTone(toneId);
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(globalToneId: toneId);
    }
    if (firebaseReady && _currentUser != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(_currentUser!.uid)
            .update({'globalToneId': toneId});
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> updateContactTone(String contactId, String? toneId) async {
    await notifications.setContactTone(contactId, toneId);
    if (firebaseReady && _currentUser != null) {
      try {
        final ref = FirebaseFirestore.instance
            .collection('users')
            .doc(_currentUser!.uid)
            .collection('notificationPrefs')
            .doc(contactId);
        if (toneId == null || toneId.isEmpty) {
          await ref.delete();
        } else {
          final tone = NotificationTone.byId(toneId);
          await ref.set({
            'toneId': tone.id,
            'channelId': tone.channelId,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  // ===========================================================================
  // REPORTS & OWNER CONTROL PANEL
  // ===========================================================================

  Future<void> submitReport({
    required String targetUserId,
    required String targetUserName,
    String? chatId,
    String? messageId,
    String? messageSnippet,
    required String reason,
    required String details,
  }) async {
    final me = _currentUser;
    if (me == null) return;
    final id = 'rep_${DateTime.now().millisecondsSinceEpoch}';
    final item = ReportItem(
      id: id,
      reporterId: me.uid,
      reporterName: me.name,
      targetUserId: targetUserId,
      targetUserName: targetUserName,
      chatId: chatId,
      messageId: messageId,
      messageSnippet: messageSnippet,
      reason: reason,
      details: details.trim(),
      status: 'open',
      createdAt: DateTime.now(),
    );

    if (firebaseReady) {
      await FirebaseFirestore.instance.collection('reports').doc(id).set(item.toMap());
    } else {
      _reports.insert(0, item);
      notifyListeners();
    }

    // إشعار فوري للمالك إن كان هو من يتصفح أو في وضع المعاينة
    if (isOwner) {
      await notifications.sendTestNotification(
        title: 'بلاغ جديد - العثمانيون',
        body: '${me.name} أبلغ عن $targetUserName ($reason)',
        toneId: 'tone_royal_alert',
        channelId: AppConfig.reportsChannelId,
      );
    }
  }

  Future<void> updateReportStatus(
    String reportId,
    String newStatus, {
    String? ownerNote,
  }) async {
    if (!isOwner) return;
    if (firebaseReady) {
      await FirebaseFirestore.instance.collection('reports').doc(reportId).update({
        'status': newStatus,
        if (ownerNote != null) 'ownerNote': ownerNote,
      });
    } else {
      final idx = _reports.indexWhere((r) => r.id == reportId);
      if (idx >= 0) {
        _reports[idx] = _reports[idx].copyWith(
          status: newStatus,
          ownerNote: ownerNote,
        );
        notifyListeners();
      }
    }
  }

  Future<void> toggleBanUser(String uid) async {
    if (!isOwner) return;
    final idx = _users.indexWhere((u) => u.uid == uid);
    if (idx < 0 || _users[idx].isOwner) return;
    final nextBanned = !_users[idx].isBanned;

    if (firebaseReady) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'isBanned': nextBanned});
    } else {
      _users[idx] = _users[idx].copyWith(isBanned: nextBanned);
      notifyListeners();
    }
  }

  Future<void> toggleVerifyUser(String uid) async {
    if (!isOwner) return;
    final idx = _users.indexWhere((u) => u.uid == uid);
    if (idx < 0) return;
    final nextVerified = !_users[idx].isVerified;

    if (firebaseReady) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'isVerified': nextVerified});
    } else {
      _users[idx] = _users[idx].copyWith(isVerified: nextVerified);
      notifyListeners();
    }
  }

  Future<void> toggleModeratorRole(String uid) async {
    if (!isOwner) return;
    final idx = _users.indexWhere((u) => u.uid == uid);
    if (idx < 0 || _users[idx].isOwner) return;
    final nextRole = _users[idx].role == 'moderator' ? 'member' : 'moderator';

    if (firebaseReady) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'role': nextRole});
    } else {
      _users[idx] = _users[idx].copyWith(role: nextRole);
      notifyListeners();
    }
  }

  Future<void> sendAnnouncement({
    required String title,
    required String body,
  }) async {
    if (!isOwner || title.trim().isEmpty || body.trim().isEmpty) return;
    final id = 'ann_${DateTime.now().millisecondsSinceEpoch}';
    final item = AnnouncementItem(
      id: id,
      title: title.trim(),
      body: body.trim(),
      authorName: _currentUser?.name ?? 'مالك العثمانيون',
      createdAt: DateTime.now(),
    );

    if (firebaseReady) {
      await FirebaseFirestore.instance
          .collection('announcements')
          .doc(id)
          .set(item.toMap());
    } else {
      _announcements.insert(0, item);
      notifyListeners();
    }

    await notifications.sendTestNotification(
      title: 'إعلان رسمي: ${item.title}',
      body: item.body,
      toneId: 'tone_crescent_bell',
      channelId: AppConfig.announcementsChannelId,
    );
  }

  void setRegistrationOpen(bool value) {
    if (!isOwner) return;
    _registrationOpen = value;
    notifyListeners();
  }

  void setMaintenanceMode(bool value, {String? message}) {
    if (!isOwner) return;
    _maintenanceMode = value;
    if (message != null && message.trim().isNotEmpty) {
      _maintenanceMessage = message.trim();
    }
    notifyListeners();
  }

  void addStatus(String text, int bgColor) {
    final me = _currentUser;
    if (me == null || text.trim().isEmpty) return;
    _statuses.insert(
      0,
      StatusStory(
        id: 'st_${DateTime.now().millisecondsSinceEpoch}',
        userName: me.name,
        text: text.trim(),
        bgColor: bgColor,
        createdAt: DateTime.now(),
        isOwner: me.isOwner,
      ),
    );
    notifyListeners();
  }

  // ===========================================================================
  // DEMO DATA (Used ONLY when google-services.json is not yet attached)
  // ===========================================================================

  void _seedDemoData() {
    final now = DateTime.now();
    _users.addAll([
      AppUser(
        uid: 'demo_owner',
        phone: '+249127558891',
        name: 'أبو بكر العثماني',
        bio: 'مالك ومؤسس تطبيق العثمانيون',
        avatarColor: 0xFF0B4635,
        role: 'owner',
        isVerified: true,
        isOnline: true,
        lastSeen: now,
      ),
      AppUser(
        uid: 'u_mohamed',
        phone: '+249912300111',
        name: 'محمد عثمان',
        bio: 'الخرطوم • العثمانيون',
        avatarColor: 0xFF177A5D,
        role: 'moderator',
        isVerified: true,
        isOnline: true,
        lastSeen: now.subtract(const Duration(minutes: 2)),
      ),
      AppUser(
        uid: 'u_fatima',
        phone: '+249923456789',
        name: 'فاطمة حسن',
        bio: 'سبحان الله وبحمده',
        avatarColor: 0xFF8C5A1E,
        isOnline: false,
        lastSeen: now.subtract(const Duration(minutes: 28)),
      ),
      AppUser(
        uid: 'u_tariq',
        phone: '+966512345678',
        name: 'طارق إدريس',
        bio: 'متاح للمراسلات السريعة',
        avatarColor: 0xFF1D4E6B,
        isOnline: true,
        lastSeen: now.subtract(const Duration(minutes: 5)),
      ),
      AppUser(
        uid: 'u_salim',
        phone: '+201012345678',
        name: 'سالم الزبير',
        bio: 'تواصل عبر الرسائل',
        avatarColor: 0xFF6B3553,
        isOnline: false,
        lastSeen: now.subtract(const Duration(hours: 3)),
      ),
    ]);

    _chats.addAll([
      ChatThread(
        id: 'grp_diwan',
        isGroup: true,
        title: 'ديوان العثمانيون الرسمي',
        participants: ['demo_owner', 'u_mohamed', 'u_fatima', 'u_tariq'],
        lastMessage: 'محمد عثمان: تم تفعيل نغمات الإشعارات المخصصة بنجاح!',
        lastMessageAt: now.subtract(const Duration(minutes: 4)),
        lastSenderId: 'u_mohamed',
        unreadCount: 2,
        avatarColor: 0xFF0B4635,
        isPinned: true,
      ),
      ChatThread(
        id: 'dm_mohamed',
        title: 'محمد عثمان',
        peerId: 'u_mohamed',
        peerPhone: '+249912300111',
        participants: ['demo_owner', 'u_mohamed'],
        lastMessage: 'السلام عليكم، يمكنك تجربة نغمة خاصة لمحادثتي من أيقونة الجرس بالأعلى 🔔',
        lastMessageAt: now.subtract(const Duration(minutes: 12)),
        lastSenderId: 'u_mohamed',
        unreadCount: 1,
        avatarColor: 0xFF177A5D,
      ),
      ChatThread(
        id: 'dm_fatima',
        title: 'فاطمة حسن',
        peerId: 'u_fatima',
        peerPhone: '+249923456789',
        participants: ['demo_owner', 'u_fatima'],
        lastMessage: 'التطبيق سريع والتصميم مريح جداً ما شاء الله',
        lastMessageAt: now.subtract(const Duration(hours: 1)),
        lastSenderId: 'u_fatima',
        unreadCount: 0,
        avatarColor: 0xFF8C5A1E,
      ),
      ChatThread(
        id: 'dm_tariq',
        title: 'طارق إدريس',
        peerId: 'u_tariq',
        peerPhone: '+966512345678',
        participants: ['demo_owner', 'u_tariq'],
        lastMessage: 'وصلني كود التحقق وتعمل الإشعارات من الخلفية تماماً',
        lastMessageAt: now.subtract(const Duration(hours: 4)),
        lastSenderId: 'u_tariq',
        unreadCount: 0,
        avatarColor: 0xFF1D4E6B,
      ),
    ]);

    _messagesByChat['grp_diwan'] = [
      ChatMessage(
        id: 'm1',
        chatId: 'grp_diwan',
        senderId: 'demo_owner',
        senderName: 'أبو بكر العثماني',
        text: 'أهلاً وسهلاً بكم جميعاً في تطبيق العثمانيون 🌿',
        createdAt: now.subtract(const Duration(hours: 2)),
        status: 'read',
      ),
      ChatMessage(
        id: 'm2',
        chatId: 'grp_diwan',
        senderId: 'u_tariq',
        senderName: 'طارق إدريس',
        text: 'ما شاء الله، واجهة أنيقة وسريعة جداً.',
        createdAt: now.subtract(const Duration(minutes: 45)),
        status: 'read',
      ),
      ChatMessage(
        id: 'm3',
        chatId: 'grp_diwan',
        senderId: 'u_mohamed',
        senderName: 'محمد عثمان',
        text: 'تم تفعيل نغمات الإشعارات المخصصة بنجاح!',
        createdAt: now.subtract(const Duration(minutes: 4)),
        status: 'delivered',
        reactions: {'demo_owner': '❤️'},
      ),
    ];

    _messagesByChat['dm_mohamed'] = [
      ChatMessage(
        id: 'dm1',
        chatId: 'dm_mohamed',
        senderId: 'demo_owner',
        senderName: 'أبو بكر العثماني',
        text: 'يا محمد، هل جربت قنوات الإشعارات الجديدة؟',
        createdAt: now.subtract(const Duration(minutes: 18)),
        status: 'read',
      ),
      ChatMessage(
        id: 'dm2',
        chatId: 'dm_mohamed',
        senderId: 'u_mohamed',
        senderName: 'محمد عثمان',
        text: 'السلام عليكم، يمكنك تجربة نغمة خاصة لمحادثتي من أيقونة الجرس بالأعلى 🔔',
        createdAt: now.subtract(const Duration(minutes: 12)),
        status: 'delivered',
      ),
    ];

    _messagesByChat['dm_fatima'] = [
      ChatMessage(
        id: 'df1',
        chatId: 'dm_fatima',
        senderId: 'u_fatima',
        senderName: 'فاطمة حسن',
        text: 'التطبيق سريع والتصميم مريح جداً ما شاء الله',
        createdAt: now.subtract(const Duration(hours: 1)),
        status: 'read',
      ),
    ];

    _messagesByChat['dm_tariq'] = [
      ChatMessage(
        id: 'dt1',
        chatId: 'dm_tariq',
        senderId: 'u_tariq',
        senderName: 'طارق إدريس',
        text: 'وصلني كود التحقق وتعمل الإشعارات من الخلفية تماماً',
        createdAt: now.subtract(const Duration(hours: 4)),
        status: 'read',
      ),
    ];

    _reports.addAll([
      ReportItem(
        id: 'rep_1',
        reporterId: 'u_fatima',
        reporterName: 'فاطمة حسن',
        targetUserId: 'u_salim',
        targetUserName: 'سالم الزبير',
        chatId: 'grp_diwan',
        messageSnippet: 'روابط إعلانية متكررة في المجموعة',
        reason: 'إزعاج / سبام',
        details: 'أرسل نفس الإعلان ثلاث مرات متتالية.',
        status: 'open',
        createdAt: now.subtract(const Duration(minutes: 35)),
      ),
      ReportItem(
        id: 'rep_2',
        reporterId: 'u_tariq',
        reporterName: 'طارق إدريس',
        targetUserId: 'u_salim',
        targetUserName: 'سالم الزبير',
        reason: 'انتحال شخصية',
        details: 'يستخدم صورة مشابهة لأحد المشرفين، يرجى التحقق.',
        status: 'reviewing',
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
    ]);

    _announcements.add(
      AnnouncementItem(
        id: 'ann_1',
        title: 'مرحباً بكم في العثمانيون 1.0',
        body: 'تم إضافة 6 نغمات مخصصة مع دعم كامل لإشعارات أندرويد في الخلفية.',
        authorName: 'أبو بكر العثماني',
        createdAt: now.subtract(const Duration(hours: 6)),
      ),
    );

    _statuses.addAll([
      StatusStory(
        id: 'st_1',
        userName: 'أبو بكر العثماني',
        text: 'أهلاً بكم في الإصدار الأول من تطبيق العثمانيون ✨',
        bgColor: 0xFF0B4635,
        createdAt: now.subtract(const Duration(minutes: 50)),
        isOwner: true,
      ),
      StatusStory(
        id: 'st_2',
        userName: 'محمد عثمان',
        text: 'جمعة مباركة على الجميع من الخرطوم 🇸🇩',
        bgColor: 0xFF8C5A1E,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
    ]);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _cancelDataListeners();
    super.dispose();
  }
}
