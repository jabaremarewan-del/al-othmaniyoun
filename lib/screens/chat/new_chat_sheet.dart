import 'package:flutter/material.dart';

import '../../models/country_code.dart';
import '../../services/app_state.dart';
import '../../theme/ottoman_theme.dart';
import 'chat_screen.dart';

class NewChatSheet extends StatefulWidget {
  final AppState appState;

  const NewChatSheet({super.key, required this.appState});

  static Future<void> show(BuildContext context, AppState appState) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => NewChatSheet(appState: appState),
    );
  }

  @override
  State<NewChatSheet> createState() => _NewChatSheetState();
}

class _NewChatSheetState extends State<NewChatSheet> {
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _groupCtrl = TextEditingController();
  CountryCode _country = CountryCode.sudan;
  final Set<String> _selectedMembers = {};
  bool _creatingGroup = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _groupCtrl.dispose();
    super.dispose();
  }

  Future<void> _startDirectChat() async {
    final digits = _phoneCtrl.text.trim().replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل رقم هاتف صحيحاً')),
      );
      return;
    }
    final clean = digits.replaceFirst(RegExp(r'^0+'), '');
    final full = '${_country.dialCode}$clean';
    final thread = await widget.appState.startOrOpenChatWithPhone(fullPhone: full);
    if (!mounted) return;
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(appState: widget.appState, chat: thread),
      ),
    );
  }

  Future<void> _createGroup() async {
    if (_groupCtrl.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب اسم المجموعة أولاً')),
      );
      return;
    }
    final thread = await widget.appState.createGroupChat(
      title: _groupCtrl.text,
      memberIds: _selectedMembers.toList(),
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(appState: widget.appState, chat: thread),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = widget.appState.currentUser?.uid;
    final others = widget.appState.users.where((u) => u.uid != me).toList();
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 4, 18, bottom + 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _creatingGroup ? 'إنشاء مجموعة جديدة' : 'محادثة جديدة',
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => _creatingGroup = !_creatingGroup),
                    icon: Icon(_creatingGroup ? Icons.person_rounded : Icons.group_add_rounded),
                    label: Text(_creatingGroup ? 'فردية' : 'مجموعة'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (!_creatingGroup) ...[
                Row(
                  children: [
                    DropdownButton<CountryCode>(
                      value: _country,
                      underline: const SizedBox.shrink(),
                      items: CountryCode.all
                          .take(15)
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text('${c.flag} ${c.dialCode}'),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _country = v);
                      },
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        textDirection: TextDirection.ltr,
                        decoration: InputDecoration(
                          hintText: _country.example,
                          labelText: 'رقم الهاتف',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _startDirectChat,
                  icon: const Icon(Icons.chat_rounded),
                  label: const Text('بدء المراسلة بالرقم'),
                ),
              ] else ...[
                TextField(
                  controller: _groupCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم المجموعة',
                    prefixIcon: Icon(Icons.groups_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _createGroup,
                  icon: const Icon(Icons.check_rounded),
                  label: Text('إنشاء المجموعة (${_selectedMembers.length} أعضاء)'),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'المستخدمون المسجلون',
                style: TextStyle(fontWeight: FontWeight.w700, color: OttomanColors.mutedText),
              ),
              const SizedBox(height: 6),
              ...others.map((user) {
                final checked = _selectedMembers.contains(user.uid);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: Color(user.avatarColor),
                    child: Text(user.initials, style: const TextStyle(color: Colors.white)),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          user.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (user.isVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified_rounded, size: 16, color: OttomanColors.gold),
                      ],
                    ],
                  ),
                  subtitle: Text(user.phone, textDirection: TextDirection.ltr),
                  trailing: _creatingGroup
                      ? Checkbox(
                          value: checked,
                          onChanged: (_) {
                            setState(() {
                              if (checked) {
                                _selectedMembers.remove(user.uid);
                              } else {
                                _selectedMembers.add(user.uid);
                              }
                            });
                          },
                        )
                      : const Icon(Icons.chevron_left_rounded),
                  onTap: () async {
                    if (_creatingGroup) {
                      setState(() {
                        if (checked) {
                          _selectedMembers.remove(user.uid);
                        } else {
                          _selectedMembers.add(user.uid);
                        }
                      });
                    } else {
                      final thread = await widget.appState.startOrOpenChatWithPhone(
                        fullPhone: user.phone,
                        displayName: user.name,
                      );
                      if (!mounted) return;
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(appState: widget.appState, chat: thread),
                        ),
                      );
                    }
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
