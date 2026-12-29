import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';

class NotificationTone {
  final String id;
  final String titleAr;
  final String descriptionAr;
  final bool isSilent;
  final bool isSystemDefault;

  const NotificationTone({
    required this.id,
    required this.titleAr,
    required this.descriptionAr,
    this.isSilent = false,
    this.isSystemDefault = false,
  });

  String get channelId => 'ch_msg_$id';

  static const List<NotificationTone> catalog = [
    NotificationTone(
      id: 'tone_ottoman_chime',
      titleAr: 'نغمة العثماني',
      descriptionAr: 'مقام حجازي هادئ ومميز (الافتراضية)',
    ),
    NotificationTone(
      id: 'tone_crescent_bell',
      titleAr: 'جرس الهلال',
      descriptionAr: 'رنين معدني مزدوج واضح',
    ),
    NotificationTone(
      id: 'tone_classic_ping',
      titleAr: 'رنين كلاسيكي',
      descriptionAr: 'تنبيه مراسلة سريع وخفيف',
    ),
    NotificationTone(
      id: 'tone_warm_oud',
      titleAr: 'وتر العود',
      descriptionAr: 'نغمة دافئة بنبض شرقي',
    ),
    NotificationTone(
      id: 'tone_royal_alert',
      titleAr: 'تنبيه سلطاني',
      descriptionAr: 'نغمة صاعدة عالية الوضوح',
    ),
    NotificationTone(
      id: 'tone_gentle_drop',
      titleAr: 'قطرة هادئة',
      descriptionAr: 'صوت قطرة ناعم ولطيف',
    ),
    NotificationTone(
      id: 'system_default',
      titleAr: 'نغمة النظام الافتراضية',
      descriptionAr: 'استخدام نغمة إشعارات الهاتف',
      isSystemDefault: true,
    ),
    NotificationTone(
      id: 'silent',
      titleAr: 'صامت',
      descriptionAr: 'إشعار مرئي بدون صوت',
      isSilent: true,
    ),
  ];

  static NotificationTone byId(String? id) {
    return catalog.firstWhere(
      (t) => t.id == id,
      orElse: () => catalog.first,
    );
  }
}

class AppUser {
  final String uid;
  final String phone;
  final String name;
  final String bio;
  final int avatarColor;
  final String role; // 'owner' | 'moderator' | 'member'
  final bool isVerified;
  final bool isBanned;
  final bool isOnline;
  final String globalToneId;
  final String? fcmToken;
  final DateTime lastSeen;

  const AppUser({
    required this.uid,
    required this.phone,
    required this.name,
    this.bio = 'متاح على تطبيق العثمانيون',
    this.avatarColor = 0xFF0F5C46,
    this.role = 'member',
    this.isVerified = false,
    this.isBanned = false,
    this.isOnline = false,
    this.globalToneId = 'tone_ottoman_chime',
    this.fcmToken,
    required this.lastSeen,
  });

  bool get isOwner => role == 'owner';
  bool get isModerator => role == 'moderator' || role == 'owner';

  String get initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'ع';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.characters.first;
    return '${parts.first.characters.first}${parts.last.characters.first}';
  }

  AppUser copyWith({
    String? name,
    String? bio,
    int? avatarColor,
    String? role,
    bool? isVerified,
    bool? isBanned,
    bool? isOnline,
    String? globalToneId,
    String? fcmToken,
    DateTime? lastSeen,
  }) {
    return AppUser(
      uid: uid,
      phone: phone,
      name: name ?? this.name,
      bio: bio ?? this.bio,
      avatarColor: avatarColor ?? this.avatarColor,
      role: role ?? this.role,
      isVerified: isVerified ?? this.isVerified,
      isBanned: isBanned ?? this.isBanned,
      isOnline: isOnline ?? this.isOnline,
      globalToneId: globalToneId ?? this.globalToneId,
      fcmToken: fcmToken ?? this.fcmToken,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'phone': phone,
        'name': name,
        'bio': bio,
        'avatarColor': avatarColor,
        'role': role,
        'isVerified': isVerified,
        'isBanned': isBanned,
        'isOnline': isOnline,
        'globalToneId': globalToneId,
        'fcmToken': fcmToken,
        'lastSeen': Timestamp.fromDate(lastSeen),
      };

  factory AppUser.fromMap(Map<String, dynamic> map) {
    final ls = map['lastSeen'];
    return AppUser(
      uid: (map['uid'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      name: (map['name'] ?? 'مستخدم').toString(),
      bio: (map['bio'] ?? 'متاح على تطبيق العثمانيون').toString(),
      avatarColor: (map['avatarColor'] as num?)?.toInt() ?? 0xFF0F5C46,
      role: (map['role'] ?? 'member').toString(),
      isVerified: map['isVerified'] == true,
      isBanned: map['isBanned'] == true,
      isOnline: map['isOnline'] == true,
      globalToneId: (map['globalToneId'] ?? 'tone_ottoman_chime').toString(),
      fcmToken: map['fcmToken']?.toString(),
      lastSeen: ls is Timestamp ? ls.toDate() : DateTime.now(),
    );
  }
}

class ChatMessage {
  final String id;
  final String chatId;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime createdAt;
  final String status; // 'sent' | 'delivered' | 'read'
  final String? replyToText;
  final String? replyToSender;
  final Map<String, String> reactions; // userId -> emoji
  final bool isDeleted;

  const ChatMessage({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.createdAt,
    this.status = 'sent',
    this.replyToText,
    this.replyToSender,
    this.reactions = const {},
    this.isDeleted = false,
  });

  ChatMessage copyWith({
    String? status,
    Map<String, String>? reactions,
    bool? isDeleted,
    String? text,
  }) {
    return ChatMessage(
      id: id,
      chatId: chatId,
      senderId: senderId,
      senderName: senderName,
      text: text ?? this.text,
      createdAt: createdAt,
      status: status ?? this.status,
      replyToText: replyToText,
      replyToSender: replyToSender,
      reactions: reactions ?? this.reactions,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'chatId': chatId,
        'senderId': senderId,
        'senderName': senderName,
        'text': text,
        'createdAt': Timestamp.fromDate(createdAt),
        'status': status,
        'replyToText': replyToText,
        'replyToSender': replyToSender,
        'reactions': reactions,
        'isDeleted': isDeleted,
      };

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    final ts = map['createdAt'];
    final rawReactions = map['reactions'];
    return ChatMessage(
      id: (map['id'] ?? '').toString(),
      chatId: (map['chatId'] ?? '').toString(),
      senderId: (map['senderId'] ?? '').toString(),
      senderName: (map['senderName'] ?? '').toString(),
      text: (map['text'] ?? '').toString(),
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
      status: (map['status'] ?? 'sent').toString(),
      replyToText: map['replyToText']?.toString(),
      replyToSender: map['replyToSender']?.toString(),
      reactions: rawReactions is Map
          ? rawReactions.map((k, v) => MapEntry(k.toString(), v.toString()))
          : const {},
      isDeleted: map['isDeleted'] == true,
    );
  }
}

class ChatThread {
  final String id;
  final bool isGroup;
  final String title;
  final String? peerId;
  final String? peerPhone;
  final List<String> participants;
  final String lastMessage;
  final DateTime lastMessageAt;
  final String lastSenderId;
  final int unreadCount;
  final int avatarColor;
  final bool isPinned;
  final bool isMuted;

  const ChatThread({
    required this.id,
    this.isGroup = false,
    required this.title,
    this.peerId,
    this.peerPhone,
    required this.participants,
    required this.lastMessage,
    required this.lastMessageAt,
    this.lastSenderId = '',
    this.unreadCount = 0,
    this.avatarColor = 0xFF0F5C46,
    this.isPinned = false,
    this.isMuted = false,
  });

  ChatThread copyWith({
    String? lastMessage,
    DateTime? lastMessageAt,
    String? lastSenderId,
    int? unreadCount,
    bool? isPinned,
    bool? isMuted,
  }) {
    return ChatThread(
      id: id,
      isGroup: isGroup,
      title: title,
      peerId: peerId,
      peerPhone: peerPhone,
      participants: participants,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      lastSenderId: lastSenderId ?? this.lastSenderId,
      unreadCount: unreadCount ?? this.unreadCount,
      avatarColor: avatarColor,
      isPinned: isPinned ?? this.isPinned,
      isMuted: isMuted ?? this.isMuted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'isGroup': isGroup,
        'title': title,
        'peerId': peerId,
        'peerPhone': peerPhone,
        'participants': participants,
        'lastMessage': lastMessage,
        'lastMessageAt': Timestamp.fromDate(lastMessageAt),
        'lastSenderId': lastSenderId,
        'avatarColor': avatarColor,
        'isPinned': isPinned,
      };

  factory ChatThread.fromMap(Map<String, dynamic> map, {String? currentUid}) {
    final ts = map['lastMessageAt'];
    final parts = (map['participants'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final isGroup = map['isGroup'] == true;
    String? peerId = map['peerId']?.toString();
    if (!isGroup && currentUid != null) {
      final other = parts.where((id) => id != currentUid).toList();
      if (other.isNotEmpty) peerId = other.first;
    }
    return ChatThread(
      id: (map['id'] ?? '').toString(),
      isGroup: isGroup,
      title: (map['title'] ?? 'محادثة').toString(),
      peerId: peerId,
      peerPhone: map['peerPhone']?.toString(),
      participants: parts,
      lastMessage: (map['lastMessage'] ?? '').toString(),
      lastMessageAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
      lastSenderId: (map['lastSenderId'] ?? '').toString(),
      unreadCount: (map['unreadCount'] as num?)?.toInt() ?? 0,
      avatarColor: (map['avatarColor'] as num?)?.toInt() ?? 0xFF0F5C46,
      isPinned: map['isPinned'] == true,
      isMuted: map['isMuted'] == true,
    );
  }
}

class ReportItem {
  final String id;
  final String reporterId;
  final String reporterName;
  final String targetUserId;
  final String targetUserName;
  final String? chatId;
  final String? messageId;
  final String? messageSnippet;
  final String reason;
  final String details;
  final String status; // 'open' | 'reviewing' | 'resolved' | 'dismissed'
  final DateTime createdAt;
  final String? ownerNote;

  const ReportItem({
    required this.id,
    required this.reporterId,
    required this.reporterName,
    required this.targetUserId,
    required this.targetUserName,
    this.chatId,
    this.messageId,
    this.messageSnippet,
    required this.reason,
    this.details = '',
    this.status = 'open',
    required this.createdAt,
    this.ownerNote,
  });

  ReportItem copyWith({String? status, String? ownerNote}) => ReportItem(
        id: id,
        reporterId: reporterId,
        reporterName: reporterName,
        targetUserId: targetUserId,
        targetUserName: targetUserName,
        chatId: chatId,
        messageId: messageId,
        messageSnippet: messageSnippet,
        reason: reason,
        details: details,
        status: status ?? this.status,
        createdAt: createdAt,
        ownerNote: ownerNote ?? this.ownerNote,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'reporterId': reporterId,
        'reporterName': reporterName,
        'targetUserId': targetUserId,
        'targetUserName': targetUserName,
        'chatId': chatId,
        'messageId': messageId,
        'messageSnippet': messageSnippet,
        'reason': reason,
        'details': details,
        'status': status,
        'createdAt': Timestamp.fromDate(createdAt),
        'ownerNote': ownerNote,
      };

  factory ReportItem.fromMap(Map<String, dynamic> map) {
    final ts = map['createdAt'];
    return ReportItem(
      id: (map['id'] ?? '').toString(),
      reporterId: (map['reporterId'] ?? '').toString(),
      reporterName: (map['reporterName'] ?? '').toString(),
      targetUserId: (map['targetUserId'] ?? '').toString(),
      targetUserName: (map['targetUserName'] ?? '').toString(),
      chatId: map['chatId']?.toString(),
      messageId: map['messageId']?.toString(),
      messageSnippet: map['messageSnippet']?.toString(),
      reason: (map['reason'] ?? 'أخرى').toString(),
      details: (map['details'] ?? '').toString(),
      status: (map['status'] ?? 'open').toString(),
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
      ownerNote: map['ownerNote']?.toString(),
    );
  }
}

class AnnouncementItem {
  final String id;
  final String title;
  final String body;
  final String authorName;
  final DateTime createdAt;

  const AnnouncementItem({
    required this.id,
    required this.title,
    required this.body,
    required this.authorName,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'body': body,
        'authorName': authorName,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory AnnouncementItem.fromMap(Map<String, dynamic> map) {
    final ts = map['createdAt'];
    return AnnouncementItem(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      body: (map['body'] ?? '').toString(),
      authorName: (map['authorName'] ?? 'المالك').toString(),
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
    );
  }
}

class StatusStory {
  final String id;
  final String userName;
  final String text;
  final int bgColor;
  final DateTime createdAt;
  final bool isOwner;

  const StatusStory({
    required this.id,
    required this.userName,
    required this.text,
    required this.bgColor,
    required this.createdAt,
    this.isOwner = false,
  });
}
