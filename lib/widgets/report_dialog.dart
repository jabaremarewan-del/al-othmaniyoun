import 'package:flutter/material.dart';

import '../services/app_state.dart';
import '../theme/ottoman_theme.dart';

class ReportSheet extends StatefulWidget {
  final AppState appState;
  final String targetUserId;
  final String targetUserName;
  final String? chatId;
  final String? messageId;
  final String? messageSnippet;

  const ReportSheet({
    super.key,
    required this.appState,
    required this.targetUserId,
    required this.targetUserName,
    this.chatId,
    this.messageId,
    this.messageSnippet,
  });

  static Future<void> show(
    BuildContext context, {
    required AppState appState,
    required String targetUserId,
    required String targetUserName,
    String? chatId,
    String? messageId,
    String? messageSnippet,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ReportSheet(
        appState: appState,
        targetUserId: targetUserId,
        targetUserName: targetUserName,
        chatId: chatId,
        messageId: messageId,
        messageSnippet: messageSnippet,
      ),
    );
  }

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  static const List<String> _reasons = [
    'إزعاج / سبام',
    'محتوى مسيء',
    'انتحال شخصية',
    'احتيال أو روابط مشبوهة',
    'تهديد أو مضايقة',
    'أخرى',
  ];

  String _selectedReason = _reasons.first;
  final TextEditingController _detailsCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _detailsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    await widget.appState.submitReport(
      targetUserId: widget.targetUserId,
      targetUserName: widget.targetUserName,
      chatId: widget.chatId,
      messageId: widget.messageId,
      messageSnippet: widget.messageSnippet,
      reason: _selectedReason,
      details: _detailsCtrl.text,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم إرسال البلاغ مباشرة إلى مالك تطبيق العثمانيون للمراجعة'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: OttomanColors.danger.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.flag_rounded, color: OttomanColors.danger),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'إرسال بلاغ إلى المالك',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'المُبلَّغ عنه: ${widget.targetUserName}',
                        style: const TextStyle(color: OttomanColors.mutedText, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (widget.messageSnippet != null && widget.messageSnippet!.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: const Border(
                    right: BorderSide(color: OttomanColors.danger, width: 3),
                  ),
                ),
                child: Text(
                  widget.messageSnippet!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text('سبب البلاغ', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _reasons.map((r) {
                final selected = r == _selectedReason;
                return ChoiceChip(
                  label: Text(r),
                  selected: selected,
                  selectedColor: OttomanColors.emerald.withValues(alpha: 0.16),
                  onSelected: (_) => setState(() => _selectedReason = r),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _detailsCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'تفاصيل إضافية (اختياري)',
                hintText: 'اشرح للمالك ما حدث لمساعدته في اتخاذ الإجراء المناسب...',
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _submitting ? null : _submit,
              style: ElevatedButton.styleFrom(backgroundColor: OttomanColors.danger),
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded),
              label: const Text('إرسال البلاغ الآن'),
            ),
          ],
        ),
      ),
    );
  }
}
