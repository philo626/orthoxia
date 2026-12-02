import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/security_guard_service.dart';
import '../../core/theme/app_palette.dart';

/// Modern 3-Step In-App Email OTP Password Reset Sheet:
/// Step 0: Enter email -> sends 6-digit OTP code from Orthodoxia's dedicated email
/// Step 1: Enter 6-digit OTP code (individual auto-advancing boxes + 60s resend timer)
/// Step 2: Enter & confirm new password -> updates password & pre-fills Login form
/// Includes seamless 1-tap Firebase reset link fallback so users are never blocked.
class PasswordResetOtpSheet extends StatefulWidget {
  final String initialEmail;
  final void Function(String email, String newPassword)? onPasswordResetSuccess;

  const PasswordResetOtpSheet({
    super.key,
    this.initialEmail = '',
    this.onPasswordResetSuccess,
  });

  @override
  State<PasswordResetOtpSheet> createState() => _PasswordResetOtpSheetState();
}

class _PasswordResetOtpSheetState extends State<PasswordResetOtpSheet> {
  final FirebaseService _firebase = FirebaseService();
  late final TextEditingController _emailCtrl;
  final List<TextEditingController> _otpCtrls =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpNodes = List.generate(6, (_) => FocusNode());
  final TextEditingController _newPassCtrl = TextEditingController();
  final TextEditingController _confirmPassCtrl = TextEditingController();

  int _step = 0; // 0 = Email, 1 = 6-digit OTP, 2 = New Password
  bool _busy = false;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _showFallbackLinkOption = false;
  bool _isSuccess = false;
  String? _feedback;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(
      text: FirebaseService.normalizeEmail(widget.initialEmail),
    );
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _emailCtrl.dispose();
    for (final c in _otpCtrls) {
      c.dispose();
    }
    for (final n in _otpNodes) {
      n.dispose();
    }
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  String get _otpCode => _otpCtrls.map((c) => c.text.trim()).join();

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        t.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _sendOtp() async {
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    final email = FirebaseService.normalizeEmail(_emailCtrl.text);
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      setState(() {
        _isSuccess = false;
        _feedback = 'من فضلك اكتب الإيميل بتاعك بشكل صحيح الأول.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _feedback = null;
      _isSuccess = false;
    });

    final res = await _firebase.requestPasswordResetOtp(email);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _isSuccess = res.success;
      _feedback = res.message;
      if (res.success) {
        _step = 1;
        _showFallbackLinkOption = false;
        _startResendCooldown();
      } else if (res.errorCode == 'otp-endpoint-not-deployed' ||
          res.errorCode == 'daily-limit-reached') {
        _showFallbackLinkOption = true;
      }
    });
    if (res.success) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _otpNodes.first.requestFocus();
      });
    }
  }

  Future<void> _sendFallbackFirebaseLink() async {
    HapticFeedback.lightImpact();
    setState(() {
      _busy = true;
      _feedback = null;
    });
    final res = await _firebase.sendPasswordResetEmail(_emailCtrl.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _isSuccess = res.success;
      _feedback = res.message;
    });
  }

  void _goToNewPasswordStep() {
    HapticFeedback.lightImpact();
    if (_otpCode.length != 6) {
      setState(() {
        _isSuccess = false;
        _feedback = 'من فضلك اكتب الـ ٦ أرقام كاملة اللي وصلتك على الإيميل.';
      });
      return;
    }
    setState(() {
      _feedback = null;
      _isSuccess = false;
      _step = 2;
    });
  }

  Future<void> _confirmNewPassword() async {
    HapticFeedback.mediumImpact();
    FocusScope.of(context).unfocus();
    final newPass = _newPassCtrl.text;
    final confirmPass = _confirmPassCtrl.text;

    final pwdErr = SecurityGuardService.validateNewPassword(newPass);
    if (pwdErr != null) {
      setState(() {
        _isSuccess = false;
        _feedback = pwdErr;
      });
      return;
    }
    if (newPass != confirmPass) {
      setState(() {
        _isSuccess = false;
        _feedback = 'كلمتا المرور غير متطابقتين — اتأكد إنك كتبتهم زي بعض.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _feedback = null;
      _isSuccess = false;
    });

    final email = FirebaseService.normalizeEmail(_emailCtrl.text);
    final res = await _firebase.confirmPasswordResetOtp(
      email: email,
      otpCode: _otpCode,
      newPassword: newPass,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _isSuccess = res.success;
      _feedback = res.message;
    });

    if (res.success) {
      widget.onPasswordResetSuccess?.call(email, newPass);
      await Future.delayed(const Duration(milliseconds: 900));
      if (mounted) Navigator.pop(context);
    } else if (res.errorCode == 'wrong-otp' ||
        res.errorCode == 'otp-expired' ||
        res.errorCode == 'otp-not-found') {
      setState(() => _step = 1);
    }
  }

  void _handleOtpBoxChanged(int index, String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 1) {
      // User pasted full 6-digit code!
      for (int i = 0; i < 6; i++) {
        _otpCtrls[i].text = i < digits.length ? digits[i] : '';
      }
      FocusScope.of(context).unfocus();
      setState(() {});
      return;
    }
    _otpCtrls[index].text = digits;
    if (digits.isNotEmpty && index < 5) {
      _otpNodes[index + 1].requestFocus();
    } else if (digits.isEmpty && index > 0) {
      _otpNodes[index - 1].requestFocus();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: p.goldBorder)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Header
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: p.goldSoft,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: p.goldBorder),
                    ),
                    child: Icon(Icons.lock_reset_rounded, color: p.accent, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'استعادة كلمة المرور بكود التحقق',
                          style: GoogleFonts.amiri(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                        Text(
                          'خطوات بسيطة وآمنة زي أكبر التطبيقات العالمية',
                          style: GoogleFonts.cairo(fontSize: 11.5, color: p.inkMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 3-Step Visual Progress Bar
              Row(
                children: [
                  _stepPill(p, 0, '١. الإيميل'),
                  _stepConnector(p, _step >= 1),
                  _stepPill(p, 1, '٢. الكود'),
                  _stepConnector(p, _step >= 2),
                  _stepPill(p, 2, '٣. كلمة السر'),
                ],
              ),

              const SizedBox(height: 18),

              // STEP 0: EMAIL INPUT
              if (_step == 0) ...[
                Text(
                  'اكتب الإيميل اللي سجّلت بيه، وهنبعتلك عليه كود تحقق من ٦ أرقام تغيّر بيه كلمة المرور فوراً من جوا التطبيق:',
                  style: GoogleFonts.cairo(
                    fontSize: 12.5,
                    color: p.inkSecondary,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 14),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    enableSuggestions: false,
                    style: GoogleFonts.cairo(color: p.ink, fontSize: 14),
                    decoration: const InputDecoration(
                      hintText: 'name@gmail.com',
                      prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: _busy ? null : _sendOtp,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _busy
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: p.onAccent,
                          ),
                        )
                      : const Icon(Icons.mark_email_read_outlined, size: 19),
                  label: Text(
                    'إرسال كود التحقق (٦ أرقام)',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () {
                              final email = FirebaseService.normalizeEmail(_emailCtrl.text);
                              if (!email.contains('@')) {
                                setState(() {
                                  _isSuccess = false;
                                  _feedback = 'اكتب الإيميل الأول قبل إدخال الكود.';
                                });
                                return;
                              }
                              setState(() {
                                _feedback = null;
                                _step = 1;
                              });
                            },
                      child: Text(
                        'معايا الكود بالفعل ←',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: p.accent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _busy ? null : _sendFallbackFirebaseLink,
                      child: Text(
                        _showFallbackLinkOption
                            ? 'إرسال رابط استعادة فوري بديل'
                            : 'أو ابعت رابط للإيميل',
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          color: _showFallbackLinkOption ? p.accent : p.inkMuted,
                          fontWeight: _showFallbackLinkOption
                              ? FontWeight.bold
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              // STEP 1: 6-DIGIT OTP CODE ENTRY
              if (_step == 1) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: p.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.alternate_email_rounded, size: 17, color: p.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          FirebaseService.normalizeEmail(_emailCtrl.text),
                          textDirection: TextDirection.ltr,
                          style: GoogleFonts.cairo(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(() {
                          _step = 0;
                          _feedback = null;
                        }),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: Text(
                          'تعديل',
                          style: GoogleFonts.cairo(fontSize: 11.5, color: p.accent),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'أدخل كود التحقق المكوّن من ٦ أرقام اللي وصلك على الإيميل:',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(fontSize: 12.5, color: p.inkSecondary),
                ),
                const SizedBox(height: 12),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (i) {
                      return SizedBox(
                        width: 46,
                        height: 54,
                        child: TextField(
                          controller: _otpCtrls[i],
                          focusNode: _otpNodes[i],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          maxLength: 6,
                          style: GoogleFonts.cairo(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: p.ink,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            contentPadding: EdgeInsets.zero,
                            filled: true,
                            fillColor: p.surfaceSubtle,
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: p.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: p.accent, width: 1.8),
                            ),
                          ),
                          onChanged: (v) => _handleOtpBoxChanged(i, v),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _busy ? null : _goToNewPasswordStep,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'متابعة لكتابة كلمة المرور الجديدة',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: (_resendSeconds > 0 || _busy) ? null : _sendOtp,
                    child: Text(
                      _resendSeconds > 0
                          ? 'إعادة إرسال الكود خلال $_resendSeconds ثانية'
                          : 'إعادة إرسال الكود على الإيميل',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        color: _resendSeconds > 0 ? p.inkMuted : p.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],

              // STEP 2: NEW PASSWORD + CONFIRM PASSWORD
              if (_step == 2) ...[
                Text(
                  'اكتب كلمة المرور الجديدة لحسابك (${FirebaseService.normalizeEmail(_emailCtrl.text)}):',
                  style: GoogleFonts.cairo(
                    fontSize: 12.5,
                    color: p.inkSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _newPassCtrl,
                  obscureText: _obscureNew,
                  style: GoogleFonts.cairo(color: p.ink, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'كلمة المرور الجديدة (٨ أحرف بحروف وأرقام)',
                    prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureNew
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: p.inkMuted,
                        size: 20,
                      ),
                      onPressed: () => setState(() => _obscureNew = !_obscureNew),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _confirmPassCtrl,
                  obscureText: _obscureConfirm,
                  style: GoogleFonts.cairo(color: p.ink, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'تأكيد كلمة المرور الجديدة',
                    prefixIcon: const Icon(Icons.verified_user_outlined, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: p.inkMuted,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _busy ? null : _confirmNewPassword,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _busy
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: p.onAccent,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline_rounded, size: 19),
                  label: Text(
                    'حفظ كلمة المرور الجديدة الآن',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ],

              // Feedback Banner
              if (_feedback != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                  decoration: BoxDecoration(
                    color: (_isSuccess ? p.sage : p.danger).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (_isSuccess ? p.sage : p.danger).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    _feedback!,
                    style: GoogleFonts.cairo(
                      fontSize: 12.2,
                      color: _isSuccess ? p.sage : p.danger,
                      fontWeight: FontWeight.w600,
                      height: 1.55,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepPill(AppPalette p, int index, String label) {
    final done = _step > index;
    final active = _step == index;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        decoration: BoxDecoration(
          color: active
              ? p.accent
              : done
                  ? p.goldSoft
                  : p.surfaceSubtle,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active || done ? p.accent : p.border,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.cairo(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: active
                ? p.onAccent
                : done
                    ? p.accent
                    : p.inkMuted,
          ),
        ),
      ),
    );
  }

  Widget _stepConnector(AppPalette p, bool reached) {
    return Container(
      width: 12,
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      color: reached ? p.accent : p.border,
    );
  }
}
