import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/notification_service.dart';
import '../theme/ottoman_theme.dart';

class TonePickerSheet extends StatefulWidget {
  final String title;
  final String? subtitle;
  final String currentToneId;
  final bool allowResetToDefault;
  final String? contactId;
  final ValueChanged<String?> onSelected;

  const TonePickerSheet({
    super.key,
    required this.title,
    this.subtitle,
    required this.currentToneId,
    this.allowResetToDefault = false,
    this.contactId,
    required this.onSelected,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    String? subtitle,
    required String currentToneId,
    bool allowResetToDefault = false,
    String? contactId,
    required ValueChanged<String?> onSelected,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => TonePickerSheet(
        title: title,
        subtitle: subtitle,
        currentToneId: currentToneId,
        allowResetToDefault: allowResetToDefault,
        contactId: contactId,
        onSelected: onSelected,
      ),
    );
  }

  @override
  State<TonePickerSheet> createState() => _TonePickerSheetState();
}

class _TonePickerSheetState extends State<TonePickerSheet> {
  late String _selectedId;
  String? _playingId;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.currentToneId;
  }

  @override
  void dispose() {
    NotificationService.instance.stopPreview();
    super.dispose();
  }

  Future<void> _preview(NotificationTone tone) async {
    if (tone.isSilent) return;
    setState(() => _playingId = tone.id);
    await NotificationService.instance.previewTone(tone.id);
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted && _playingId == tone.id) {
        setState(() => _playingId = null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              if (widget.subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  widget.subtitle!,
                  style: const TextStyle(color: OttomanColors.mutedText, fontSize: 13),
                ),
              ],
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: NotificationTone.catalog.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final tone = NotificationTone.catalog[index];
                    final selected = _selectedId == tone.id;
                    final isPlaying = _playingId == tone.id;
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        setState(() => _selectedId = tone.id);
                        _preview(tone);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: selected
                              ? OttomanColors.emerald.withValues(alpha: 0.10)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? OttomanColors.emerald
                                : Colors.grey.withValues(alpha: 0.22),
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: selected
                                  ? OttomanColors.emerald
                                  : OttomanColors.mutedText,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tone.titleAr,
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    tone.descriptionAr,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: OttomanColors.mutedText,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'قناة أندرويد: ${tone.channelId}',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: OttomanColors.emerald.withValues(alpha: 0.8),
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!tone.isSilent)
                              IconButton(
                                tooltip: 'معاينة النغمة',
                                onPressed: () => _preview(tone),
                                icon: Icon(
                                  isPlaying
                                      ? Icons.graphic_eq_rounded
                                      : Icons.play_circle_fill_rounded,
                                  color: OttomanColors.gold,
                                  size: 30,
                                ),
                              )
                            else
                              const Icon(Icons.volume_off_rounded, color: OttomanColors.mutedText),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final tone = NotificationTone.byId(_selectedId);
                        await NotificationService.instance.sendTestNotification(
                          title: widget.contactId != null
                              ? 'رسالة تجريبية (${widget.title})'
                              : 'العثمانيون - اختبار النغمة',
                          body: 'تم تشغيل قناة ${tone.channelId} بنجاح (${tone.titleAr})',
                          toneId: tone.id,
                          senderId: widget.contactId,
                        );
                      },
                      icon: const Icon(Icons.notifications_active_rounded),
                      label: const Text('اختبر الإشعار'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        widget.onSelected(_selectedId);
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('حفظ النغمة'),
                    ),
                  ),
                ],
              ),
              if (widget.allowResetToDefault) ...[
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: () {
                    widget.onSelected(null);
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: const Text('إرجاع إلى نغمة الرسائل العامة'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
