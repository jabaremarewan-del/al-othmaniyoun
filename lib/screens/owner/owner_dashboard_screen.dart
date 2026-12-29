import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/ottoman_theme.dart';

class OwnerDashboardScreen extends StatefulWidget {
  final AppState appState;
  final bool embedded;

  const OwnerDashboardScreen({
    super.key,
    required this.appState,
    this.embedded = false,
  });

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  String _reportFilter = 'all';
  String _userSearch = '';
  final TextEditingController _annTitleCtrl = TextEditingController();
  final TextEditingController _annBodyCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _annTitleCtrl.dispose();
    _annBodyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        if (!widget.appState.isOwner) {
          return Scaffold(
            appBar: widget.embedded ? null : AppBar(title: const Text('لوحة المالك')),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_rounded, size: 56, color: OttomanColors.mutedText),
                    SizedBox(height: 12),
                    Text(
                      'هذه اللوحة مخصصة لمالك تطبيق العثمانيون فقط',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final users = widget.appState.users;
        final reports = widget.appState.reports;
        final openCount = reports.where((r) => r.status == 'open').length;
        final bannedCount = users.where((u) => u.isBanned).length;

        final body = Column(
          children: [
            // Owner KPI banner
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              color: OttomanColors.emerald,
              child: Column(
                children: [
                  Row(
                    children: [
                      _KpiTile(
                        label: 'المستخدمون',
                        value: '${users.length}',
                        icon: Icons.people_rounded,
                      ),
                      const SizedBox(width: 8),
                      _KpiTile(
                        label: 'الدردشات',
                        value: '${widget.appState.chats.length}',
                        icon: Icons.chat_rounded,
                      ),
                      const SizedBox(width: 8),
                      _KpiTile(
                        label: 'بلاغات مفتوحة',
                        value: '$openCount',
                        icon: Icons.flag_rounded,
                        highlight: openCount > 0,
                      ),
                      const SizedBox(width: 8),
                      _KpiTile(
                        label: 'محظورون',
                        value: '$bannedCount',
                        icon: Icons.block_rounded,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              color: OttomanColors.emeraldDark,
              child: TabBar(
                controller: _tabCtrl,
                indicatorColor: OttomanColors.gold,
                labelColor: OttomanColors.gold,
                unselectedLabelColor: Colors.white70,
                labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                tabs: [
                  Tab(text: 'البلاغات ($openCount)'),
                  const Tab(text: 'المستخدمون'),
                  const Tab(text: 'إعلانات'),
                  const Tab(text: 'التحكم'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabCtrl,
                children: [
                  _buildReportsTab(reports),
                  _buildUsersTab(users),
                  _buildBroadcastTab(),
                  _buildControlsTab(),
                ],
              ),
            ),
          ],
        );

        if (widget.embedded) return body;
        return Scaffold(
          appBar: AppBar(
            title: const Row(
              children: [
                Icon(Icons.shield_rounded, color: OttomanColors.gold, size: 22),
                SizedBox(width: 8),
                Text('لوحة تحكم المالك'),
              ],
            ),
          ),
          body: body,
        );
      },
    );
  }

  Widget _buildReportsTab(List<ReportItem> allReports) {
    final filtered = _reportFilter == 'all'
        ? allReports
        : allReports.where((r) => r.status == _reportFilter).toList();

    final filters = const [
      ('all', 'الكل'),
      ('open', 'مفتوحة'),
      ('reviewing', 'قيد المراجعة'),
      ('resolved', 'تم الحل'),
      ('dismissed', 'مرفوضة'),
    ];

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Row(
            children: filters.map((f) {
              final selected = _reportFilter == f.$1;
              return Padding(
                padding: const EdgeInsets.only(left: 6),
                child: ChoiceChip(
                  label: Text(f.$2),
                  selected: selected,
                  onSelected: (_) => setState(() => _reportFilter = f.$1),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'لا توجد بلاغات ضمن هذا التصنيف حالياً',
                    style: TextStyle(color: OttomanColors.mutedText),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final r = filtered[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _ReportStatusBadge(status: r.status),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    r.reason,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                Text(
                                  DateFormat('MM/dd HH:mm').format(r.createdAt),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: OttomanColors.mutedText,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text('المُبلِّغ: ${r.reporterName}'),
                            Text(
                              'المُبلَّغ عنه: ${r.targetUserName}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            if (r.messageSnippet != null &&
                                r.messageSnippet!.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.grey.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                  border: const Border(
                                    right: BorderSide(color: OttomanColors.danger, width: 3),
                                  ),
                                ),
                                child: Text(
                                  '"${r.messageSnippet}"',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ],
                            if (r.details.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                r.details,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: OttomanColors.mutedText,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                if (r.status != 'resolved')
                                  FilledButton.tonalIcon(
                                    onPressed: () => widget.appState
                                        .updateReportStatus(r.id, 'resolved'),
                                    icon: const Icon(Icons.check_rounded, size: 18),
                                    label: const Text('تم الحل'),
                                  ),
                                if (r.status == 'open')
                                  OutlinedButton.icon(
                                    onPressed: () => widget.appState
                                        .updateReportStatus(r.id, 'reviewing'),
                                    icon: const Icon(Icons.visibility_rounded, size: 18),
                                    label: const Text('قيد المراجعة'),
                                  ),
                                if (r.status != 'dismissed')
                                  OutlinedButton.icon(
                                    onPressed: () => widget.appState
                                        .updateReportStatus(r.id, 'dismissed'),
                                    icon: const Icon(Icons.close_rounded, size: 18),
                                    label: const Text('رفض'),
                                  ),
                                if (r.chatId != null && r.messageId != null)
                                  OutlinedButton.icon(
                                    onPressed: () async {
                                      await widget.appState
                                          .deleteMessage(r.chatId!, r.messageId!);
                                      await widget.appState
                                          .updateReportStatus(r.id, 'resolved');
                                    },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: OttomanColors.danger,
                                    ),
                                    icon: const Icon(Icons.delete_rounded, size: 18),
                                    label: const Text('حذف الرسالة'),
                                  ),
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    await widget.appState.toggleBanUser(r.targetUserId);
                                    await widget.appState
                                        .updateReportStatus(r.id, 'resolved');
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم تحديث حالة حظر ${r.targetUserName}',
                                        ),
                                      ),
                                    );
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: OttomanColors.danger,
                                  ),
                                  icon: const Icon(Icons.block_rounded, size: 18),
                                  label: const Text('حظر المستخدم'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildUsersTab(List<AppUser> allUsers) {
    final filtered = allUsers.where((u) {
      final q = _userSearch.trim().toLowerCase();
      if (q.isEmpty) return true;
      return u.name.toLowerCase().contains(q) || u.phone.contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            onChanged: (v) => setState(() => _userSearch = v),
            decoration: const InputDecoration(
              hintText: 'ابحث عن مستخدم بالاسم أو رقم الهاتف...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final u = filtered[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: u.isBanned
                        ? OttomanColors.danger
                        : Color(u.avatarColor),
                    child: Text(
                      u.initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          u.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (u.isVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified_rounded,
                            size: 16, color: OttomanColors.gold),
                      ],
                      if (u.isOwner) ...[
                        const SizedBox(width: 6),
                        _MiniTag(label: 'مالك', color: OttomanColors.gold),
                      ] else if (u.role == 'moderator') ...[
                        const SizedBox(width: 6),
                        _MiniTag(label: 'مشرف', color: OttomanColors.emeraldMid),
                      ],
                      if (u.isBanned) ...[
                        const SizedBox(width: 6),
                        _MiniTag(label: 'محظور', color: OttomanColors.danger),
                      ],
                    ],
                  ),
                  subtitle: Text(u.phone, textDirection: TextDirection.ltr),
                  trailing: u.isOwner
                      ? const Icon(Icons.shield_rounded, color: OttomanColors.gold)
                      : PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'verify') {
                              widget.appState.toggleVerifyUser(u.uid);
                            } else if (action == 'mod') {
                              widget.appState.toggleModeratorRole(u.uid);
                            } else if (action == 'ban') {
                              widget.appState.toggleBanUser(u.uid);
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'verify',
                              child: Text(u.isVerified ? 'إزالة التوثيق' : 'توثيق الحساب'),
                            ),
                            PopupMenuItem(
                              value: 'mod',
                              child: Text(
                                u.role == 'moderator'
                                    ? 'إزالة صلاحية الإشراف'
                                    : 'ترقية إلى مشرف',
                              ),
                            ),
                            PopupMenuItem(
                              value: 'ban',
                              child: Text(
                                u.isBanned ? 'فك الحظر' : 'حظر المستخدم',
                                style: TextStyle(
                                  color: u.isBanned
                                      ? OttomanColors.emerald
                                      : OttomanColors.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBroadcastTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.campaign_rounded, color: OttomanColors.gold),
                    SizedBox(width: 8),
                    Text(
                      'إرسال إعلان رسمي لجميع المستخدمين',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _annTitleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'عنوان الإعلان',
                    hintText: 'مثال: تحديث جديد في تطبيق العثمانيون',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _annBodyCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'نص الإعلان',
                    hintText: 'اكتب الرسالة التي ستصل للجميع مع إشعار قناة الإعلانات...',
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () async {
                    if (_annTitleCtrl.text.trim().isEmpty ||
                        _annBodyCtrl.text.trim().isEmpty) {
                      return;
                    }
                    await widget.appState.sendAnnouncement(
                      title: _annTitleCtrl.text,
                      body: _annBodyCtrl.text,
                    );
                    _annTitleCtrl.clear();
                    _annBodyCtrl.clear();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم نشر الإعلان وإرسال الإشعار')),
                    );
                  },
                  icon: const Icon(Icons.send_rounded),
                  label: const Text('نشر وإرسال الإشعار الآن'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'الإعلانات السابقة',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 8),
        ...widget.appState.announcements.map(
          (a) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: OttomanColors.emerald,
                child: Icon(Icons.campaign_rounded, color: OttomanColors.gold),
              ),
              title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${a.body}\nبواسطة ${a.authorName}'),
              isThreeLine: true,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildControlsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              SwitchListTile(
                value: widget.appState.registrationOpen,
                title: const Text('السماح بتسجيل مستخدمين جدد'),
                subtitle: const Text('عند الإغلاق لا يمكن إنشاء حسابات جديدة'),
                onChanged: widget.appState.setRegistrationOpen,
              ),
              const Divider(height: 1),
              SwitchListTile(
                value: widget.appState.maintenanceMode,
                title: const Text('وضع الصيانة'),
                subtitle: Text(widget.appState.maintenanceMessage),
                onChanged: (v) => widget.appState.setMaintenanceMode(v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'حماية صلاحيات المالك في Firebase',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 6),
                const Text(
                  'قواعد Firestore المرفقة في المشروع (firebase/firestore.rules) تمنع أي مستخدم عادي من قراءة البلاغات أو حظر الآخرين أو إرسال إعلانات رسمية، وتسمح فقط لحساب المالك (role == owner).',
                  style: TextStyle(fontSize: 13, height: 1.5, color: OttomanColors.mutedText),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool highlight;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: highlight
              ? OttomanColors.danger.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, color: OttomanColors.goldSoft, size: 18),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportStatusBadge extends StatelessWidget {
  final String status;

  const _ReportStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'open' => ('مفتوح', OttomanColors.danger),
      'reviewing' => ('مراجعة', OttomanColors.warning),
      'resolved' => ('تم الحل', OttomanColors.emeraldMid),
      _ => ('مرفوض', OttomanColors.mutedText),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11.5),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniTag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}
