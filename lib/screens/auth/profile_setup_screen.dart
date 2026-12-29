import 'package:flutter/material.dart';

import '../../services/app_state.dart';
import '../../theme/ottoman_theme.dart';

class ProfileSetupScreen extends StatefulWidget {
  final AppState appState;

  const ProfileSetupScreen({super.key, required this.appState});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _bioCtrl =
      TextEditingController(text: 'متاح على تطبيق العثمانيون');
  final List<int> _palette = const [
    0xFF0B4635,
    0xFF177A5D,
    0xFF8C5A1E,
    0xFF1D4E6B,
    0xFF6B3553,
    0xFF4A4E69,
  ];
  int _selectedColor = 0xFF0B4635;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = widget.appState.currentUser?.name ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل اسمك الكريم للمتابعة')),
      );
      return;
    }
    setState(() => _saving = true);
    await widget.appState.completeProfile(
      name: _nameCtrl.text,
      bio: _bioCtrl.text,
      avatarColor: _selectedColor,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.appState.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('إعداد الملف الشخصي')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: CircleAvatar(
                radius: 48,
                backgroundColor: Color(_selectedColor),
                child: Text(
                  _nameCtrl.text.trim().isEmpty
                      ? 'ع'
                      : _nameCtrl.text.trim().characters.first,
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            if (user?.isOwner == true) ...[
              const SizedBox(height: 10),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: OttomanColors.gold.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: OttomanColors.gold),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.shield_rounded, color: OttomanColors.gold, size: 16),
                      SizedBox(width: 6),
                      Text(
                        'تم التعرّف عليك كمالك للتطبيق',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: _palette.map((c) {
                final selected = c == _selectedColor;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = c),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: OttomanColors.gold, width: 3)
                          : null,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nameCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'الاسم الكامل',
                prefixIcon: Icon(Icons.person_rounded),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _bioCtrl,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'النبذة / الحالة',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check_circle_rounded),
              label: const Text('دخول إلى العثمانيون'),
            ),
          ],
        ),
      ),
    );
  }
}
