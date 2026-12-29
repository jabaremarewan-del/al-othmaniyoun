import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../config/app_config.dart';
import '../../services/app_state.dart';
import '../../theme/ottoman_theme.dart';
import '../chat/chat_screen.dart';
import '../chat/new_chat_sheet.dart';
import '../owner/owner_dashboard_screen.dart';
import '../settings/notification_settings_screen.dart';
import '../settings/settings_screen.dart';

class HomeShell extends StatefulWidget {
  final AppState appState;

  const HomeShell({super.key, required this.appState});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _navIndex = 0;
  bool _searching = false;
  String _searchQuery = '';
  StreamSubscription<String>? _notifOpenSub;

  @override
  void initState() {
    super.initState();
    _notifOpenSub = widget.appState.notifications.onNotificationChatOpened
        .listen((chatOrSenderId) {
      if (!mounted) return;
      final match = widget.appState.chats.where(
        (c) => c.id == chatOrSenderId || c.peerId == chatOrSenderId,
      );
      if (match.isNotEmpty) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                ChatScreen(appState: widget.appState, chat: match.first),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _notifOpenSub?.cancel();
    super.dispose();
  }

  void _addStatusDialog() {
    final ctrl = TextEditingController();
    int bg = 0xFF0B4635;
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('إضافة حالة جديدة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'اكتب حالتك هنا...',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [0xFF0B4635, 0xFF8C5A1E, 0xFF1D4E6B, 0xFF6B3553]
                    .map((c) => GestureDetector(
                          onTap: () => setDialogState(() => bg = c),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: Color(c),
                              shape: BoxShape.circle,
                              border: bg == c
                                  ? Border.all(color: OttomanColors.gold, width: 2.5)
                                  : null,
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                widget.appState.addStatus(ctrl.text, bg);
                Navigator.of(context).pop();
              },
              child: const Text('نشر'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final isOwner = widget.appState.isOwner;
        final openReports = widget.appState.openReportsCount;

        final destinations = <NavigationDestination>[
          const NavigationDestination(
            icon: Icon(Icons.chat_outlined),
            selectedIcon: Icon(Icons.chat_rounded),
            label: 'الدردشات',
          ),
          const NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome_rounded),
            label: 'الحالات',
          ),
          if (isOwner)
            NavigationDestination(
              icon: Badge(
                isLabelVisible: openReports > 0,
                label: Text('$openReports'),
                child: const Icon(Icons.shield_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: openReports > 0,
                label: Text('$openReports'),
                child: const Icon(Icons.shield_rounded),
              ),
              label: 'المالك',
            ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'الإعدادات',
          ),
        ];

        final safeIndex = _navIndex.clamp(0, destinations.length - 1);
        final pages = <Widget>[
          _buildChatsTab(),
          _buildStatusTab(),
          if (isOwner) OwnerDashboardScreen(appState: widget.appState, embedded: true),
          SettingsScreen(appState: widget.appState, embedded: true),
        ];

        return Scaffold(
          appBar: AppBar(
            title: _searching
                ? TextField(
                    autofocus: true,
                    style: const TextStyle(color: Colors.white),
                    cursorColor: OttomanColors.gold,
                    decoration: const InputDecoration(
                      hintText: 'ابحث في المحادثات...',
                      hintStyle: TextStyle(color: Colors.white70),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      fillColor: Colors.transparent,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  )
                : Row(
                    children: [
                      const Icon(Icons.nights_stay_rounded,
                          color: OttomanColors.gold, size: 24),
                      const SizedBox(width: 8),
                      const Text(AppConfig.appName),
                      if (isOwner) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: OttomanColors.gold.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: OttomanColors.gold.withValues(alpha: 0.7),
                            ),
                          ),
                          child: const Text(
                            'المالك',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: OttomanColors.goldSoft,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
            actions: [
              if (safeIndex == 0)
                IconButton(
                  tooltip: _searching ? 'إغلاق البحث' : 'بحث',
                  onPressed: () => setState(() {
                    _searching = !_searching;
                    if (!_searching) _searchQuery = '';
                  }),
                  icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
                ),
              IconButton(
                tooltip: 'النغمات والإشعارات',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        NotificationSettingsScreen(appState: widget.appState),
                  ),
                ),
                icon: const Icon(Icons.notifications_active_outlined),
              ),
              if (isOwner)
                IconButton(
                  tooltip: 'لوحة المالك والبلاغات',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          OwnerDashboardScreen(appState: widget.appState),
                    ),
                  ),
                  icon: Badge(
                    isLabelVisible: openReports > 0,
                    label: Text('$openReports'),
                    child: const Icon(Icons.shield_rounded,
                        color: OttomanColors.gold),
                  ),
                ),
            ],
          ),
          body: pages[safeIndex],
          floatingActionButton: safeIndex == 0
              ? FloatingActionButton.extended(
                  onPressed: () => NewChatSheet.show(context, widget.appState),
                  icon: const Icon(Icons.add_comment_rounded),
                  label: const Text('محادثة جديدة'),
                )
              : safeIndex == 1
                  ? FloatingActionButton(
                      onPressed: _addStatusDialog,
                      child: const Icon(Icons.edit_rounded),
                    )
                  : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: safeIndex,
            onDestinationSelected: (i) => setState(() => _navIndex = i),
            destinations: destinations,
          ),
        );
      },
    );
  }

  Widget _buildChatsTab() {
    final q = _searchQuery.trim().toLowerCase();
    final chats = widget.appState.chats.where((c) {
      if (q.isEmpty) return true;
      return c.title.toLowerCase().contains(q) ||
          c.lastMessage.toLowerCase().contains(q);
    }).toList();

    final latestAnn = widget.appState.announcements.isNotEmpty
        ? widget.appState.announcements.first
        : null;

    return ListView(
      padding: const EdgeInsets.only(bottom: 90),
      children: [
        if (!widget.appState.firebaseReady)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: OttomanColors.gold.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: OttomanColors.gold.withValues(alpha: 0.7)),
            ),
            child: const Row(
              children: [
                Icon(Icons.science_rounded, size: 18, color: OttomanColors.emeraldDark),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'وضع المعاينة: النغمات وإشعارات أندرويد حقيقية بالكامل — اربط google-services.json لتفعيل السحابة.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        if (latestAnn != null)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  OttomanColors.emerald.withValues(alpha: 0.92),
                  OttomanColors.emeraldMid.withValues(alpha: 0.92),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.campaign_rounded, color: OttomanColors.gold, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        latestAnn.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      Text(
                        latestAnn.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (chats.isEmpty)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(
              child: Text(
                'لا توجد محادثات مطابقة لبحثك',
                style: TextStyle(color: OttomanColors.mutedText),
              ),
            ),
          ),
        ...chats.map((chat) {
          final targetId = chat.peerId ?? chat.id;
          final hasCustomTone =
              widget.appState.notifications.getContactCustomTone(targetId) != null;
          final timeStr = DateFormat('HH:mm').format(chat.lastMessageAt);

          return Column(
            children: [
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                leading: Stack(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Color(chat.avatarColor),
                      child: Icon(
                        chat.isGroup ? Icons.groups_rounded : Icons.person_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    if (chat.isPinned)
                      Positioned(
                        left: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: OttomanColors.gold,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.push_pin_rounded,
                              size: 11, color: OttomanColors.emeraldDark),
                        ),
                      ),
                  ],
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        chat.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15.5),
                      ),
                    ),
                    if (hasCustomTone)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(Icons.music_note_rounded,
                            size: 15, color: OttomanColors.gold),
                      ),
                    const SizedBox(width: 6),
                    Text(
                      timeStr,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: chat.unreadCount > 0
                            ? OttomanColors.emeraldMid
                            : OttomanColors.mutedText,
                        fontWeight: chat.unreadCount > 0
                            ? FontWeight.w700
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
                subtitle: Row(
                  children: [
                    Expanded(
                      child: Text(
                        chat.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: OttomanColors.mutedText,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    if (widget.appState.isChatMuted(chat.id))
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(Icons.volume_off_rounded,
                            size: 16, color: OttomanColors.mutedText),
                      ),
                    if (chat.unreadCount > 0)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: OttomanColors.emeraldMid,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${chat.unreadCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ChatScreen(appState: widget.appState, chat: chat),
                  ),
                ),
              ),
              const Divider(height: 1, indent: 78),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildStatusTab() {
    final stories = widget.appState.statuses;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: OttomanColors.emerald,
              child: Icon(Icons.add_rounded, color: OttomanColors.gold),
            ),
            title: const Text('أضف حالتك اليوم',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('شارك رسالة نصية سريعة مع جهات اتصالك'),
            onTap: _addStatusDialog,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'آخر الحالات',
          style: TextStyle(fontWeight: FontWeight.w800, color: OttomanColors.mutedText),
        ),
        const SizedBox(height: 8),
        ...stories.map(
          (st) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Color(st.bgColor),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: st.isOwner
                    ? OttomanColors.gold
                    : Colors.white.withValues(alpha: 0.15),
                width: st.isOwner ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      st.userName,
                      style: const TextStyle(
                        color: OttomanColors.goldSoft,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (st.isOwner) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified_rounded,
                          size: 16, color: OttomanColors.gold),
                    ],
                    const Spacer(),
                    Text(
                      DateFormat('HH:mm').format(st.createdAt),
                      style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  st.text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
