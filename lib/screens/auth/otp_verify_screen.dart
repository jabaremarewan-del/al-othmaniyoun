import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/app_state.dart';
import '../../theme/ottoman_theme.dart';

class OtpVerifyScreen extends StatefulWidget {
  final AppState appState;
  final String fullPhone;

  const OtpVerifyScreen({
    super.key,
    required this.appState,
    required this.fullPhone,
  });

  @override
  State<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends State<OtpVerifyScreen> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  int _secondsLeft = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _code => _controllers.map((c) => c.text).join();

  Future<void> _verify() async {
    final code = _code.trim();
    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال الأرقام الستة كاملة')),
      );
      return;
    }

    final ok = await widget.appState.verifyOtpCode(code);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else if (widget.appState.authError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.appState.authError!)),
      );
    }
  }

  Future<void> _resend() async {
    final ok = await widget.appState.sendOtpCode(widget.fullPhone, isResend: true);
    if (!mounted) return;
    if (ok) {
      _startTimer();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إعادة إرسال رمز التحقق بنجاح')),
      );
    }
  }

  void _onDigitChanged(int index, String value) {
    if (value.length > 1) {
      // Handle full 6-digit paste
      final digits = value.replaceAll(RegExp(r'\D'), '');
      for (int i = 0; i < 6; i++) {
        _controllers[i].text = i < digits.length ? digits[i] : '';
      }
      if (digits.length >= 6) {
        _focusNodes[5].unfocus();
        _verify();
      }
      return;
    }
    if (value.isNotEmpty && index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    if (_code.length == 6) {
      _verify();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تأكيد رقم الهاتف')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: OttomanColors.emerald.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.mark_email_read_rounded,
                  size: 38,
                  color: OttomanColors.emerald,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'أدخل رمز التحقق (OTP)',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'أرسلنا رسالة نصية تحتوي على 6 أرقام إلى:',
              textAlign: TextAlign.center,
              style: const TextStyle(color: OttomanColors.mutedText),
            ),
            const SizedBox(height: 4),
            Text(
              widget.fullPhone,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: OttomanColors.emerald,
              ),
            ),
            const SizedBox(height: 28),

            // 6 OTP digit boxes (LTR order)
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) {
                  return SizedBox(
                    width: 48,
                    height: 58,
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        counterText: '',
                        contentPadding: EdgeInsets.zero,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onChanged: (val) => _onDigitChanged(index, val),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 28),

            ListenableBuilder(
              listenable: widget.appState,
              builder: (context, _) {
                final loading = widget.appState.isVerifyingOtp;
                return ElevatedButton.icon(
                  onPressed: loading ? null : _verify,
                  icon: loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.verified_user_rounded),
                  label: Text(loading ? 'جارٍ التحقق...' : 'تأكيد والدخول'),
                );
              },
            ),
            const SizedBox(height: 18),
            Center(
              child: _secondsLeft > 0
                  ? Text(
                      'إعادة الإرسال متاحة بعد $_secondsLeft ثانية',
                      style: const TextStyle(color: OttomanColors.mutedText),
                    )
                  : TextButton.icon(
                      onPressed: _resend,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('إعادة إرسال الرمز'),
                    ),
            ),
            if (!widget.appState.firebaseReady) ...[
              const SizedBox(height: 22),
              TextButton(
                onPressed: () {
                  const demo = '123456';
                  for (int i = 0; i < 6; i++) {
                    _controllers[i].text = demo[i];
                  }
                  _verify();
                },
                child: const Text('تعبئة كود التجربة السريع (123456)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
