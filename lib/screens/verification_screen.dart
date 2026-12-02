import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/user_service.dart';
import 'onboarding/onboarding_dialog.dart';

import '../services/email_otp_service.dart';
import 'login_screen.dart';

class VerificationScreen extends StatefulWidget {
  final String email;
  final bool isFromRegister;
  final bool isSwitchAccount;

  const VerificationScreen({
    super.key,
    required this.email,
    this.isFromRegister = true,
    this.isSwitchAccount = false,
  });

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final List<TextEditingController> _controllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  bool _isVerifying = false;

  String _generatedCode = '';
  int _resendSeconds = 30;
  Timer? _countdownTimer;

  bool _isSendingEmail = true;
  bool _emailSent = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _generateAndSendEmailOtp();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startResendTimer() {
    _countdownTimer?.cancel();
    setState(() {
      _resendSeconds = 30;
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds > 0) {
        setState(() => _resendSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _generateAndSendEmailOtp() async {
    final random = Random();
    _generatedCode = (100000 + random.nextInt(900000)).toString();

    setState(() {
      _isSendingEmail = true;
      _errorMessage = null;
    });
    _startResendTimer();

    try {
      await EmailOtpService.sendOtpEmail(
        toEmail: widget.email,
        otpCode: _generatedCode,
      );
      if (!mounted) return;
      setState(() {
        _isSendingEmail = false;
        _emailSent = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSendingEmail = false;
        _emailSent = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _applyDigitsToBoxes(String rawText) {
    final match = RegExp(r'\d{6}').firstMatch(rawText);
    final digits = match != null
        ? match.group(0)!
        : rawText.replaceAll(RegExp(r'\D'), '');

    for (int i = 0; i < 6; i++) {
      _controllers[i].text = i < digits.length ? digits[i] : '';
    }
    final targetIndex = digits.length >= 6 ? 5 : digits.length;
    _focusNodes[targetIndex].requestFocus();
    setState(() {
      _errorMessage = null;
    });
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    final match = RegExp(r'\d{6}').firstMatch(text);

    if (match == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Belum ada 6 digit kode OTP yang disalin di clipboard.',
          ),
        ),
      );
      return;
    }

    _applyDigitsToBoxes(match.group(0)!);
  }

  String get _enteredCode => _controllers.map((c) => c.text).join();

  Future<void> _verifyCode() async {
    if (_isVerifying) return;

    final input = _enteredCode;

    if (input.length < 6) {
      setState(() {
        _errorMessage = 'Masukkan lengkap 6 digit kode OTP dari email kamu.';
      });
      return;
    }

    if (input != _generatedCode) {
      setState(() {
        _errorMessage = 'Kode OTP salah. Periksa kembali pesan di Gmail kamu.';
      });
      return;
    }

    setState(() {
      _errorMessage = null;
    });

    // Registrasi: setelah OTP berhasil, pengguna diarahkan ke Login.
    if (widget.isFromRegister) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun berhasil diverifikasi! Silakan masuk.'),
        ),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen(playIntro: false)),
        (route) => false,
      );

      return;
    }

    setState(() {
      _isVerifying = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Pengguna tidak ditemukan. Silakan login kembali.');
      }

      final onboardingCompleted = await UserService().isOnboardingCompleted(
        user.uid,
      );

      if (!mounted) return;

      if (!onboardingCompleted) {
        await showUntalkOnboarding(context);

        if (!mounted) return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verifikasi berhasil! Selamat datang di UNTALK.'),
        ),
      );

      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Gagal memeriksa data akun. Silakan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });
      }
    }
  }

  Widget _buildOtpBox(int index) {
    final bool hasError = _errorMessage != null;

    return SizedBox(
      width: 46,
      height: 56,
      child: TextField(
        controller: _controllers[index],
        focusNode: _focusNodes[index],
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 6,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Colors.black,
        ),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: Colors.white,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: hasError ? Colors.red.shade400 : Colors.grey.shade300,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: hasError ? Colors.red.shade400 : Colors.grey.shade300,
              width: hasError ? 1.4 : 1.0,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: hasError ? Colors.red.shade600 : const Color(0xFFAB1FCA),
              width: 1.8,
            ),
          ),
        ),
        onChanged: (value) {
          if (_errorMessage != null) {
            setState(() => _errorMessage = null);
          }

          if (value.length > 1) {
            _applyDigitsToBoxes(value);
            return;
          }

          if (value.isNotEmpty && index < 5) {
            _focusNodes[index + 1].requestFocus();
          } else if (value.isEmpty && index > 0) {
            _focusNodes[index - 1].requestFocus();
          }
          setState(() {});
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F6FC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.black,
          ),
          onPressed: () async {
            if (!widget.isFromRegister) {
              await FirebaseAuth.instance.signOut();
            }
            if (!context.mounted) return;
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => LoginScreen(
                    playIntro: false,
                    isSwitchAccount: widget.isSwitchAccount,
                  ),
                ),
              );
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Logo UNTALK
              Center(
                child: ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) =>
                      const LinearGradient(
                        colors: [Color(0xFFAB1FCA), Color(0xFFF87572)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ).createShader(
                        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
                      ),
                  child: const Text(
                    'UNTALK',
                    style: TextStyle(
                      fontFamily: 'Billabong',
                      fontSize: 48,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      shadows: [
                        Shadow(offset: Offset(0.8, 0.8), blurRadius: 0),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Ikon Verifikasi Email
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFAB1FCA).withValues(alpha: 0.14),
                        const Color(0xFFF87572).withValues(alpha: 0.14),
                      ],
                    ),
                  ),
                  child: const Icon(
                    Icons.mark_email_unread_outlined,
                    size: 38,
                    color: Color(0xFFAB1FCA),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              const Text(
                'Verifikasi Email',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),

              Text(
                _isSendingEmail
                    ? 'Sedang mengirimkan kode OTP 6 digit ke email\n${widget.email}...'
                    : 'Kode OTP 6 digit telah dikirimkan ke email kamu:\n${widget.email}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: Colors.grey.shade700,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),

              // Kotak Informasi Cek Email / Inbox / Spam
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFAB1FCA).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFAB1FCA).withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    if (_isSendingEmail)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Color(0xFFAB1FCA),
                        ),
                      )
                    else
                      Icon(
                        _emailSent
                            ? Icons.outgoing_mail
                            : Icons.info_outline_rounded,
                        color: const Color(0xFFAB1FCA),
                        size: 20,
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isSendingEmail
                            ? 'Mohon tunggu sebentar, kode OTP sedang dikirim ke inbox kamu...'
                            : 'Salin 6 digit kode dari notifikasi Gmail, lalu tekan "Tempel Kode" di bawah.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 6 Kotak Input Kode OTP
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) => _buildOtpBox(index)),
              ),
              const SizedBox(height: 12),

              // Tombol Sekali Klik Tempel Kode dari Clipboard
              Center(
                child: TextButton.icon(
                  onPressed: _pasteFromClipboard,
                  icon: const Icon(
                    Icons.content_paste_rounded,
                    size: 18,
                    color: Color(0xFFAB1FCA),
                  ),
                  label: const Text(
                    'Tempel Kode dari Clipboard',
                    style: TextStyle(
                      color: Color(0xFFAB1FCA),
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),

              // Kotak Peringatan Merah di Tengah Layar
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade400, width: 1.2),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: Colors.red.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 18),

              // Tombol Pill Gradasi Verifikasi
              Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFAB1FCA), Color(0xFFF87572)],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFAB1FCA).withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: (_isSendingEmail || _isVerifying)
                      ? null
                      : _verifyCode,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: _isVerifying
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Verifikasi',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 22),

              // Kirim Ulang Kode ke Email
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Tidak menerima email? ',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 13.5,
                    ),
                  ),
                  GestureDetector(
                    onTap: (_resendSeconds == 0 && !_isSendingEmail)
                        ? _generateAndSendEmailOtp
                        : null,
                    child: Text(
                      _resendSeconds > 0
                          ? 'Kirim ulang (${_resendSeconds}d)'
                          : 'Kirim Ulang Kode',
                      style: TextStyle(
                        color: (_resendSeconds > 0 || _isSendingEmail)
                            ? Colors.grey.shade500
                            : const Color(0xFFAB1FCA),
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
