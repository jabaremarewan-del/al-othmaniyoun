import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_config.dart';
import '../../models/country_code.dart';
import '../../services/app_state.dart';
import '../../theme/ottoman_theme.dart';
import 'otp_verify_screen.dart';

class PhoneAuthScreen extends StatefulWidget {
  final AppState appState;

  const PhoneAuthScreen({super.key, required this.appState});

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  CountryCode _selectedCountry = CountryCode.sudan; // الافتراضي: السودان +249
  final TextEditingController _phoneCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _openCountryPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        String query = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = CountryCode.all.where((c) {
              final q = query.trim().toLowerCase();
              if (q.isEmpty) return true;
              return c.nameAr.contains(q) ||
                  c.dialCode.contains(q) ||
                  c.iso.toLowerCase().contains(q);
            }).toList();

            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.72,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'اختر الدولة',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: TextField(
                      onChanged: (v) => setModalState(() => query = v),
                      decoration: const InputDecoration(
                        hintText: 'ابحث باسم الدولة أو رمز الاتصال مثل +249...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final country = filtered[index];
                        final selected = country.iso == _selectedCountry.iso;
                        return ListTile(
                          leading: Text(country.flag, style: const TextStyle(fontSize: 26)),
                          title: Text(
                            country.nameAr,
                            style: TextStyle(
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          trailing: Text(
                            country.dialCode,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: OttomanColors.emerald,
                            ),
                          ),
                          selected: selected,
                          onTap: () {
                            setState(() => _selectedCountry = country);
                            Navigator.of(context).pop();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _sendCode() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final raw = _phoneCtrl.text.trim().replaceFirst(RegExp(r'^0+'), '');
    final fullPhone = '${_selectedCountry.dialCode}$raw';

    final ok = await widget.appState.sendOtpCode(fullPhone);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpVerifyScreen(
            appState: widget.appState,
            fullPhone: fullPhone,
          ),
        ),
      );
    } else if (widget.appState.authError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.appState.authError!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Column(
        children: [
          // Header with Ottoman emerald gradient & crescent emblem
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 58, 24, 34),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  OttomanColors.emerald,
                  OttomanColors.emeraldMid,
                  OttomanColors.emeraldDark,
                ],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Column(
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: OttomanColors.cream,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: OttomanColors.gold, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.nights_stay_rounded,
                      size: 42,
                      color: OttomanColors.emerald,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  AppConfig.appName,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppConfig.appTagline,
                  style: TextStyle(
                    color: OttomanColors.goldSoft.withValues(alpha: 0.95),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!widget.appState.firebaseReady) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: OttomanColors.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: OttomanColors.gold),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info_outline_rounded,
                                color: OttomanColors.emeraldDark),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'وضع المعاينة المحلي: ملف google-services.json غير مضاف بعد، يمكنك إدخال أي رقم وأي كود من 6 أرقام لتجربة التطبيق والنغمات ولوحة المالك فوراً. بمجرد ربط Firebase يعمل SMS OTP الحقيقي تلقائياً.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  color: isDark ? Colors.white : OttomanColors.emeraldDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    const Text(
                      'التسجيل برقم الهاتف',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'سنرسل لك رمز تحقق مكوناً من 6 أرقام عبر رسالة نصية (SMS) باستخدام Firebase Phone Authentication.',
                      style: TextStyle(color: OttomanColors.mutedText, height: 1.45),
                    ),
                    const SizedBox(height: 22),

                    // Country picker card (Sudan +249 default)
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _openCountryPicker,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardTheme.color,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.withValues(alpha: 0.25)),
                        ),
                        child: Row(
                          children: [
                            Text(_selectedCountry.flag,
                                style: const TextStyle(fontSize: 26)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'الدولة',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: OttomanColors.mutedText,
                                    ),
                                  ),
                                  Text(
                                    _selectedCountry.nameAr,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              _selectedCountry.dialCode,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: OttomanColors.emerald,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.keyboard_arrow_down_rounded),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Phone number input
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: InputDecoration(
                          labelText: 'رقم الهاتف',
                          hintText: _selectedCountry.example,
                          prefixIcon: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            width: 78,
                            child: Text(
                              _selectedCountry.dialCode,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: OttomanColors.emerald,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        validator: (val) {
                          final digits = (val ?? '').replaceAll(RegExp(r'\D'), '');
                          if (digits.length < 7) {
                            return 'أدخل رقم هاتف صحيح';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(height: 24),

                    ListenableBuilder(
                      listenable: widget.appState,
                      builder: (context, _) {
                        final loading = widget.appState.isSendingOtp;
                        return ElevatedButton.icon(
                          onPressed: loading ? null : _sendCode,
                          icon: loading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.sms_rounded),
                          label: Text(
                            loading
                                ? 'جارٍ إرسال كود التحقق...'
                                : 'إرسال كود التحقق (6 أرقام)',
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    const Center(
                      child: Text(
                        'يدعم السودان (+249) افتراضياً وجميع دول العالم',
                        style: TextStyle(fontSize: 12.5, color: OttomanColors.mutedText),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
