import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_config.dart';
import '../../models/country_code.dart';
import '../../services/app_state.dart';
import '../../theme/ottoman_theme.dart';
import 'otp_verify_screen.dart';

enum _AuthMethod { phonePassword, emailPassword }

class PhoneAuthScreen extends StatefulWidget {
  final AppState appState;

  const PhoneAuthScreen({super.key, required this.appState});

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  CountryCode _selectedCountry = CountryCode.sudan; // الافتراضي: السودان +249
  _AuthMethod _method = _AuthMethod.phonePassword;
  bool _isRegister = true;
  bool _obscurePassword = true;

  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  String get _fullPhone {
    final raw = _phoneCtrl.text.trim().replaceFirst(RegExp(r'^0+'), '');
    return '${_selectedCountry.dialCode}$raw';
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

  Future<void> _submitFreeAuth() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    bool ok;
    if (_method == _AuthMethod.phonePassword) {
      ok = await widget.appState.signInWithPhoneAndPassword(
        fullPhone: _fullPhone,
        password: _passwordCtrl.text,
        isRegister: _isRegister,
      );
    } else {
      final optionalPhone = _phoneCtrl.text.trim().isNotEmpty ? _fullPhone : null;
      ok = await widget.appState.signInWithEmailAndPassword(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
        fullPhone: optionalPhone,
        isRegister: _isRegister,
      );
    }

    if (!mounted) return;
    if (!ok && widget.appState.authError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.appState.authError!)),
      );
    }
  }

  Future<void> _sendSmsOtp() async {
    final digits = _phoneCtrl.text.trim().replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل رقم هاتف صحيح أولاً لإرسال كود SMS')),
      );
      return;
    }
    final phone = _fullPhone;
    final ok = await widget.appState.sendOtpCode(phone);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpVerifyScreen(
            appState: widget.appState,
            fullPhone: phone,
          ),
        ),
      );
    } else if (widget.appState.authError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.appState.authError!)),
      );
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailCtrl.text.trim();
    if (!email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل بريدك الإلكتروني أولاً لاستعادة كلمة المرور')),
      );
      return;
    }
    final ok = await widget.appState.sendPasswordResetEmail(email);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني'
              : (widget.appState.authError ?? 'تعذر إرسال رابط الاستعادة'),
        ),
      ),
    );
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
            padding: const EdgeInsets.fromLTRB(24, 54, 24, 26),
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
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: Column(
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: OttomanColors.cream,
                    borderRadius: BorderRadius.circular(22),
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
                      size: 38,
                      color: OttomanColors.emerald,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  AppConfig.appName,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: OttomanColors.gold.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: OttomanColors.gold.withValues(alpha: 0.65)),
                  ),
                  child: const Text(
                    'مجاني 100% • بدون بطاقة بنكية أو رسوم SMS',
                    style: TextStyle(
                      color: OttomanColors.goldSoft,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!widget.appState.firebaseReady) ...[
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: OttomanColors.gold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: OttomanColors.gold),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info_outline_rounded,
                                color: OttomanColors.emeraldDark, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'وضع المعاينة المحلي: أدخل أي رقم/بريد وكلمة مرور (6 أحرف على الأقل) للدخول وتجربة التطبيق والنغمات ولوحة المالك فوراً.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: isDark ? Colors.white : OttomanColors.emeraldDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Auth method selector (Phone+Password FREE vs Email+Password FREE)
                    SegmentedButton<_AuthMethod>(
                      segments: const [
                        ButtonSegment(
                          value: _AuthMethod.phonePassword,
                          icon: Icon(Icons.phone_android_rounded, size: 18),
                          label: Text('رقم الهاتف'),
                        ),
                        ButtonSegment(
                          value: _AuthMethod.emailPassword,
                          icon: Icon(Icons.email_rounded, size: 18),
                          label: Text('البريد الإلكتروني'),
                        ),
                      ],
                      selected: {_method},
                      onSelectionChanged: (set) {
                        setState(() => _method = set.first);
                      },
                    ),
                    const SizedBox(height: 14),

                    // Register / Login toggle
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ChoiceChip(
                          label: const Text('إنشاء حساب جديد'),
                          selected: _isRegister,
                          onSelected: (_) => setState(() => _isRegister = true),
                        ),
                        const SizedBox(width: 10),
                        ChoiceChip(
                          label: const Text('تسجيل الدخول'),
                          selected: !_isRegister,
                          onSelected: (_) => setState(() => _isRegister = false),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Country & Phone fields (required in Phone mode, optional on Email sign-up)
                    if (_method == _AuthMethod.phonePassword || _isRegister) ...[
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: _openCountryPicker,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardTheme.color,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey.withValues(alpha: 0.25)),
                          ),
                          child: Row(
                            children: [
                              Text(_selectedCountry.flag,
                                  style: const TextStyle(fontSize: 24)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _selectedCountry.nameAr,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                _selectedCountry.dialCode,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: OttomanColors.emerald,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: TextFormField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: InputDecoration(
                            labelText: _method == _AuthMethod.phonePassword
                                ? 'رقم الهاتف'
                                : 'رقم الهاتف (اختياري للظهور)',
                            hintText: _selectedCountry.example,
                            prefixIcon: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              alignment: Alignment.center,
                              width: 72,
                              child: Text(
                                _selectedCountry.dialCode,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: OttomanColors.emerald,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                          validator: (val) {
                            if (_method == _AuthMethod.emailPassword) return null;
                            final digits = (val ?? '').replaceAll(RegExp(r'\D'), '');
                            if (digits.length < 7) {
                              return 'أدخل رقم هاتف صحيح';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    if (_method == _AuthMethod.emailPassword) ...[
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'البريد الإلكتروني',
                            hintText: 'example@gmail.com',
                            prefixIcon: Icon(Icons.alternate_email_rounded),
                          ),
                          validator: (val) {
                            if (_method != _AuthMethod.emailPassword) return null;
                            final t = (val ?? '').trim();
                            if (!t.contains('@') || !t.contains('.')) {
                              return 'أدخل بريداً إلكترونياً صحيحاً';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور',
                        hintText: '6 أحرف أو أرقام على الأقل',
                        prefixIcon: const Icon(Icons.lock_rounded),
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _obscurePassword = !_obscurePassword),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                          ),
                        ),
                      ),
                      validator: (val) {
                        if ((val ?? '').length < 6) {
                          return 'كلمة المرور 6 أحرف أو أرقام على الأقل';
                        }
                        return null;
                      },
                    ),

                    if (_isRegister) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirmCtrl,
                        obscureText: _obscurePassword,
                        decoration: const InputDecoration(
                          labelText: 'تأكيد كلمة المرور',
                          prefixIcon: Icon(Icons.lock_outline_rounded),
                        ),
                        validator: (val) {
                          if (!_isRegister) return null;
                          if (val != _passwordCtrl.text) {
                            return 'كلمتا المرور غير متطابقتين';
                          }
                          return null;
                        },
                      ),
                    ],

                    if (_method == _AuthMethod.emailPassword && !_isRegister)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _resetPassword,
                          child: const Text('نسيت كلمة المرور؟'),
                        ),
                      ),

                    const SizedBox(height: 18),

                    ListenableBuilder(
                      listenable: widget.appState,
                      builder: (context, _) {
                        final loading =
                            widget.appState.isVerifyingOtp || widget.appState.isSendingOtp;
                        return ElevatedButton.icon(
                          onPressed: loading ? null : _submitFreeAuth,
                          icon: loading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(
                                  _isRegister
                                      ? Icons.person_add_alt_1_rounded
                                      : Icons.login_rounded,
                                ),
                          label: Text(
                            loading
                                ? 'جارٍ المتابعة...'
                                : (_isRegister
                                    ? 'إنشاء الحساب والدخول'
                                    : 'تسجيل الدخول'),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 14),
                    const Divider(),
                    TextButton.icon(
                      onPressed: _sendSmsOtp,
                      icon: const Icon(Icons.sms_outlined, size: 18),
                      label: const Text(
                        'اختياري: الدخول بكود SMS (يتطلب خطة Firebase Blaze)',
                        style: TextStyle(fontSize: 12.5),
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
