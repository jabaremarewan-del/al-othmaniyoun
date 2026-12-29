import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../theme/ottoman_theme.dart';
import '../../widgets/report_dialog.dart';
import '../../widgets/tone_picker_sheet.dart';

class ChatScreen extends StatefulWidget {
  final AppState appState;
  final ChatThread chat;

  const ChatScreen({
    super.key,
    required this.appState,
    required this.chat,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  ChatMessage? _replyTo;

  @override
  void initState() {
    super.initState();
    widget.appState.watchChatMessages(widget.chat.id);
    widget.appState.markChatRead(widget.chat.id);
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  String get _toneTargetId => widget.chat.peerId ?? widget.chat.id;

  void _openCustomTonePicker() {
    final currentTone =
        widget.appState.notifications.getContactToneOrGlobal(_toneTargetId);
    final hasCustom =
        widget.appState.notifications.getContactCustomTone(_toneTargetId) != null;

    TonePickerSheet.show(
      context,
      title: 'نغمة إشعار ${widget.chat.title}',
      subtitle: 'اختر نغمة أندرويد مخصصة تعمل حتى عند إغلاق التطبيق تماماً',
      currentToneId: currentTone,
      allowResetToDefault: hasCustom,
      contactId: _toneTargetId,
      onSelected: (toneId) async {
        await widget.appState.updateContactTone(_toneTargetId, toneId);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              toneId == null
                  ? 'تمت إعادة المحادثة إلى النغمة العامة'
                  : 'تم تعيين "${NotificationTone.byId(toneId).titleAr}" لهذه المحادثة',
            ),
          ),
        );
      },
    );
  }

  void _send() {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    widget.appState.sendMessage(
      chatId: widget.chat.id,
      text: text,
      replyTo: _replyTo,
    );
    _msgCtrl.clear();
    setState(() => _replyTo = null);
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showMessageActions(ChatMessage msg, bool isMine) {
    final emojis = ['❤️', '👍', '🤲', '😄', '🔥', '✅'];
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: emojis.map((e) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () {
                      widget.appState.toggleReaction(widget.chat.id, msg.id, e);
                      Navigator.of(context).pop();
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(e, style: const TextStyle(fontSize: 26)),
                    ),
                  );
                }).toList(),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.reply_rounded),
                title: const Text('رد على الرسالة'),
                onTap: () {
                  Navigator.of(context).pop();
                  setState(() => _replyTo = msg);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('نسخ النص'),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: msg.text));
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم نسخ الرسالة')),
                  );
                },
              ),
              if (!isMine && !msg.isDeleted)
                ListTile(
                  leading: const Icon(Icons.flag_rounded, color: OttomanColors.danger),
                  title: const Text(
                    'إبلاغ عن هذه الرسالة للمالك',
                    style: TextStyle(color: OttomanColors.danger),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    ReportSheet.show(
                      context,
                      appState: widget.appState,
                      targetUserId: msg.senderId,
                      targetUserName: msg.senderName,
                      chatId: widget.chat.id,
                      messageId: msg.id,
                      messageSnippet: msg.text,
                    );
                  },
                ),
              if (isMine || widget.appState.isOwner)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: OttomanColors.danger),
                  title: Text(
                    widget.appState.isOwner && !isMine
                        ? 'حذف الرسالة (صلاحية المالك)'
                        : 'حذف الرسالة',
                    style: const TextStyle(color: OttomanColors.danger),
                  ),
                  onTap: () {
                    widget.appState.deleteMessage(widget.chat.id, msg.id);
                    Navigator.of(context).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final messages = widget.appState.messagesForChat(widget.chat.id);
        final myUid = widget.appState.currentUser?.uid ?? '';
        final customToneId =
            widget.appState.notifications.getContactCustomTone(_toneTargetId);
        final isMuted = widget.appState.isChatMuted(widget.chat.id);

        return Scaffold(
          backgroundColor:
              isDark ? OttomanColors.darkSurface : OttomanColors.cream,
          appBar: AppBar(
            titleSpacing: 0,
            title: Row(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: Color(widget.chat.avatarColor),
                  child: Icon(
                    widget.chat.isGroup ? Icons.groups_rounded : Icons.person_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.chat.title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        widget.chat.isGroup
                            ? '${widget.chat.participants.length} أعضاء'
                            : (customToneId != null
                                ? 'نغمة: ${NotificationTone.byId(customToneId).titleAr}'
                                : 'متصل الآن'),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: OttomanColors.goldSoft.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'تخصيص نغمة الإشعار لهذه المحادثة',
                onPressed: _openCustomTonePicker,
                icon: Icon(
                  customToneId != null
                      ? Icons.notifications_active_rounded
                      : Icons.music_note_rounded,
                  color: customToneId != null ? OttomanColors.gold : Colors.white,
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'tone':
                      _openCustomTonePicker();
                    case 'mute':
                      widget.appState.toggleMuteChat(widget.chat.id);
                    case 'report':
                      ReportSheet.show(
                        context,
                        appState: widget.appState,
                        targetUserId: widget.chat.peerId ?? widget.chat.id,
                        targetUserName: widget.chat.title,
                        chatId: widget.chat.id,
                      );
                    case 'block':
                      if (widget.chat.peerId != null) {
                        widget.appState.toggleBlockUser(widget.chat.peerId!);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم تحديث حالة الحظر')),
                        );
                      }
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'tone',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.music_note_rounded),
                      title: Text('نغمة مخصصة لهذه المحادثة'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'mute',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        isMuted ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                      ),
                      title: Text(isMuted ? 'إلغاء كتم الإشعارات' : 'كتم الإشعارات'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'report',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.flag_rounded, color: OttomanColors.danger),
                      title: Text(
                        'إبلاغ للمالك',
                        style: TextStyle(color: OttomanColors.danger),
                      ),
                    ),
                  ),
                  if (!widget.chat.isGroup && widget.chat.peerId != null)
                    PopupMenuItem(
                      value: 'block',
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.block_rounded),
                        title: Text(
                          widget.appState.isUserBlocked(widget.chat.peerId!)
                              ? 'إلغاء الحظر'
                              : 'حظر المستخدم',
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          body: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: OttomanPatternPainter(isDark: isDark),
                ),
              ),
              Column(
                children: [
                  Expanded(
                    child: messages.isEmpty
                        ? Center(
                            child: Container(
                              margin: const EdgeInsets.all(24),
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: isDark ? OttomanColors.darkCard : Colors.white,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.lock_rounded, color: OttomanColors.gold, size: 32),
                                  SizedBox(height: 8),
                                  Text(
                                    'ابدأ محادثة آمنة في العثمانيون',
                                    style: TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'يمكنك تخصيص نغمة إشعار مستقلة لهذه المحادثة من زر الجرس بالأعلى.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: OttomanColors.mutedText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollCtrl,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                            itemCount: messages.length,
                            itemBuilder: (context, index) {
                              final msg = messages[index];
                              final isMine = msg.senderId == myUid;
                              return _MessageBubble(
                                msg: msg,
                                isMine: isMine,
                                isGroup: widget.chat.isGroup,
                                isDark: isDark,
                                onLongPress: () => _showMessageActions(msg, isMine),
                              );
                            },
                          ),
                  ),
                  if (_replyTo != null)
                    Container(
                      margin: const EdgeInsets.fromLTRB(10, 0, 10, 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? OttomanColors.darkCard : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: const Border(
                          right: BorderSide(color: OttomanColors.gold, width: 4),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'رد على ${_replyTo!.senderName}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: OttomanColors.emerald,
                                  ),
                                ),
                                Text(
                                  _replyTo!.text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(() => _replyTo = null),
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                        ],
                      ),
                    ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: isDark ? OttomanColors.darkCard : Colors.white,
                                borderRadius: BorderRadius.circular(28),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.06),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      _msgCtrl.text = '${_msgCtrl.text} 🌿';
                                      _msgCtrl.selection = TextSelection.fromPosition(
                                        TextPosition(offset: _msgCtrl.text.length),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.sentiment_satisfied_alt_rounded,
                                      color: OttomanColors.mutedText,
                                    ),
                                  ),
                                  Expanded(
                                    child: TextField(
                                      controller: _msgCtrl,
                                      minLines: 1,
                                      maxLines: 4,
                                      textInputAction: TextInputAction.send,
                                      onSubmitted: (_) => _send(),
                                      decoration: const InputDecoration(
                                        hintText: 'اكتب رسالتك...',
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        fillColor: Colors.transparent,
                                        contentPadding:
                                            EdgeInsets.symmetric(vertical: 12),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'إرفاق',
                                    onPressed: () {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'لرفع الصور والوسائط فعّل Firebase Storage في مشروعك',
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.attach_file_rounded,
                                      color: OttomanColors.mutedText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Material(
                            color: OttomanColors.emerald,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _send,
                              child: const Padding(
                                padding: EdgeInsets.all(13),
                                child: Icon(Icons.send_rounded, color: Colors.white, size: 22),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage msg;
  final bool isMine;
  final bool isGroup;
  final bool isDark;
  final VoidCallback onLongPress;

  const _MessageBubble({
    required this.msg,
    required this.isMine,
    required this.isGroup,
    required this.isDark,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isMine
        ? (isDark ? OttomanColors.darkOutgoing : OttomanColors.outgoingBubble)
        : (isDark ? OttomanColors.darkCard : OttomanColors.incomingBubble);
    final timeStr = DateFormat('HH:mm').format(msg.createdAt);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78,
          ),
          margin: const EdgeInsets.symmetric(vertical: 3.5),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: isMine ? const Radius.circular(16) : const Radius.circular(4),
              bottomRight: isMine ? const Radius.circular(4) : const Radius.circular(16),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isGroup && !isMine)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    msg.senderName,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: OttomanColors.emeraldMid,
                    ),
                  ),
                ),
              if (msg.replyToText != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 5),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                    borderRadius: BorderRadius.circular(8),
                    border: const Border(
                      right: BorderSide(color: OttomanColors.gold, width: 3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        msg.replyToSender ?? '',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: OttomanColors.emerald,
                        ),
                      ),
                      Text(
                        msg.replyToText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              Text(
                msg.text,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.38,
                  fontStyle: msg.isDeleted ? FontStyle.italic : FontStyle.normal,
                  color: msg.isDeleted ? OttomanColors.mutedText : null,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    timeStr,
                    style: const TextStyle(fontSize: 10.5, color: OttomanColors.mutedText),
                  ),
                  if (isMine) ...[
                    const SizedBox(width: 4),
                    Icon(
                      msg.status == 'sent' ? Icons.done_rounded : Icons.done_all_rounded,
                      size: 15,
                      color: msg.status == 'read'
                          ? OttomanColors.gold
                          : OttomanColors.mutedText,
                    ),
                  ],
                  if (msg.reactions.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        msg.reactions.values.toSet().join(' '),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
