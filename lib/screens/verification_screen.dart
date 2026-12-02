import 'dart:async';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'login_screen.dart';

class VerificationScreen extends StatefulWidget {
  final String email;
  final bool isFromRegister;

  const VerificationScreen({
    super.key,
    required this.email,
    this.isFromRegister = true,
  });

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  String _generatedCode = '';
  int _resendSeconds = 30;
  Timer? _countdownTimer;
  Timer? _notifDelayTimer;
  OverlayEntry? _overlayEntry;

  @override
  void initState() {
    super.initState();
    _generateAndNotifyCode();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _notifDelayTimer?.cancel();
    _removeNotificationBanner();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _generateAndNotifyCode() {
    final random = Random();
    _generatedCode = (100000 + random.nextInt(900000)).toString();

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

    _notifDelayTimer?.cancel();
    _notifDelayTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) {
        _showTopCodeNotification(_generatedCode);
      }
    });
  }

  void _removeNotificationBanner() {
    if (_overlayEntry != null) {
      if (_overlayEntry!.mounted) {
        _overlayEntry!.remove();
      }
      _overlayEntry = null;
    }
  }

  void _showTopCodeNotification(String code) {
    _removeNotificationBanner();

    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (ctx) => _TopOtpNotificationBanner(
        code: code,
        email: widget.email,
        onTapAutoFill: () {
          _fillCodeAutomatically(code);
          _removeNotificationBanner();
        },
        onDismiss: _removeNotificationBanner,
      ),
    );

    overlay.insert(_overlayEntry!);
  }

  void _fillCodeAutomatically(String code) {
    for (int i = 0; i < 6 && i < code.length; i++) {
      _controllers[i].text = code[i];
    }
    _focusNodes[5].requestFocus();
    setState(() {});
  }

  String get _enteredCode => _controllers.map((c) => c.text).join();

  void _verifyCode() {
    final input = _enteredCode;
    if (input.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan lengkap 6 digit kode verifikasi.'),
        ),
      );
      return;
    }

    if (input != _generatedCode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kode verifikasi salah. Cek kembali notifikasi di atas.'),
          backgroundColor: Color(0xFFF87572),
        ),
      );
      return;
    }

    _removeNotificationBanner();

    if (widget.isFromRegister) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun berhasil diverifikasi! Silakan masuk.'),
        ),
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(playIntro: false),
        ),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verifikasi berhasil! Selamat datang di UNTALK.'),
        ),
      );
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/home',
        (route) => false,
      );
    }
  }

  Widget _buildOtpBox(int index) {
    return SizedBox(
      width: 46,
      height: 56,
      child: TextField(
        controller: _controllers[index],
        focusNode: _focusNodes[index],
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 1,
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
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: Color(0xFFAB1FCA),
              width: 1.8,
            ),
          ),
        ),
        onChanged: (value) {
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
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black),
          onPressed: () async {
            _removeNotificationBanner();
            if (!widget.isFromRegister) {
              await FirebaseAuth.instance.signOut();
            }
            if (context.mounted) Navigator.pop(context);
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
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [
                      Color(0xFFAB1FCA),
                      Color(0xFFF87572),
                    ],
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
                        Shadow(
                          offset: Offset(0.8, 0.8),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Ikon Verifikasi Gradasi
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
                    Icons.mark_email_read_outlined,
                    size: 38,
                    color: Color(0xFFAB1FCA),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                'Verifikasi Akun',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),

              Text(
                'Masukkan 6 digit kode verifikasi yang dikirimkan untuk\n${widget.email}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: Colors.grey.shade700,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 30),

              // 6 Kotak Input Kode OTP
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) => _buildOtpBox(index)),
              ),
              const SizedBox(height: 28),

              // Tombol Pill Gradasi Verifikasi
              Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFAB1FCA),
                      Color(0xFFF87572),
                    ],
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
                  onPressed: _verifyCode,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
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

              // Kirim Ulang Kode & Tampilkan Ulang Notif
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Belum menerima kode? ',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 13.5,
                    ),
                  ),
                  GestureDetector(
                    onTap: _resendSeconds == 0 ? _generateAndNotifyCode : null,
                    child: Text(
                      _resendSeconds > 0
                          ? 'Kirim ulang (${_resendSeconds}d)'
                          : 'Kirim Ulang Kode',
                      style: TextStyle(
                        color: _resendSeconds > 0
                            ? Colors.grey.shade500
                            : const Color(0xFFAB1FCA),
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Center(
                child: TextButton.icon(
                  onPressed: () => _showTopCodeNotification(_generatedCode),
                  icon: const Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                    color: Color(0xFFAB1FCA),
                  ),
                  label: const Text(
                    'Tampilkan ulang notifikasi kode',
                    style: TextStyle(
                      color: Color(0xFFAB1FCA),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopOtpNotificationBanner extends StatefulWidget {
  final String code;
  final String email;
  final VoidCallback onTapAutoFill;
  final VoidCallback onDismiss;

  const _TopOtpNotificationBanner({
    required this.code,
    required this.email,
    required this.onTapAutoFill,
    required this.onDismiss,
  });

  @override
  State<_TopOtpNotificationBanner> createState() =>
      _TopOtpNotificationBannerState();
}

class _TopOtpNotificationBannerState extends State<_TopOtpNotificationBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slideController;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutBack),
    );
    _slideController.forward();
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 10,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnimation,
        child: Material(
          color: Colors.transparent,
          child: GestureDetector(
            onTap: widget.onTapAutoFill,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFAB1FCA).withValues(alpha: 0.3),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFAB1FCA), Color(0xFFF87572)],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'U',
                      style: TextStyle(
                        fontFamily: 'Billabong',
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'UNTALK Verification',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '• Baru saja',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                            ),
                            children: [
                              const TextSpan(text: 'Kode verifikasi kamu: '),
                              TextSpan(
                                text: widget.code,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  color: Color(0xFFAB1FCA),
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Ketuk untuk mengisi otomatis',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onDismiss,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Colors.grey.shade500,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}