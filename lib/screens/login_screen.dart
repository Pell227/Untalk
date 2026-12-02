import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';
import '../components/animated_auth_background.dart';
import 'register_screen.dart';
import 'verification_screen.dart';
import '../forgot_password.dart';
import '../services/user_service.dart';
import 'onboarding/onboarding_dialog.dart';

class LoginScreen extends StatefulWidget {
  final bool playIntro;
  final bool isSwitchAccount;
  final String? initialEmail;

  const LoginScreen({
    super.key,
    this.playIntro = true,
    this.isSwitchAccount = false,
    this.initialEmail,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();

  late final AnimationController _transitionController;
  late final Animation<double> _glideAnimation;

  bool _isPasswordVisible = false;
  bool _rememberMe = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null && widget.initialEmail!.isNotEmpty) {
      _emailController.text = widget.initialEmail!;
    }

    _transitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _glideAnimation = CurvedAnimation(
      parent: _transitionController,
      curve: Curves.easeOutCubic,
    );

    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted) {
        _transitionController.forward();
      }
    });
  }

  @override
  void dispose() {
    _transitionController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  List _getSavedAccounts() {
    final List result = [];
    final List<String> seenEmails = [];

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser?.email != null && currentUser!.email!.isNotEmpty) {
      final email = currentUser.email!;
      final name = (currentUser.displayName != null &&
              currentUser.displayName!.isNotEmpty)
          ? currentUser.displayName!
          : email.split('@').first;
      seenEmails.add(email);
      result.add({'name': name, 'email': email});
    }

    try {
      for (final acc in _authService.recentAccounts) {
        final email = acc['email']?.toString().trim() ?? '';
        if (email.isEmpty || seenEmails.contains(email)) continue;
        final name = acc['name']?.toString().trim() ?? '';
        seenEmails.add(email);
        result.add({
          'name': name.isNotEmpty ? name : email.split('@').first,
          'email': email,
        });
      }
    } catch (_) {}

    return result;
  }

  Future<void> _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      try {
        final email = _emailController.text.trim();
        await _authService.login(email, _passwordController.text.trim());

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => VerificationScreen(
              email: email,
              isFromRegister: false,
              isSwitchAccount: widget.isSwitchAccount,
            ),
          ),
        );
      } on FirebaseAuthException catch (e) {
        if (!mounted) return;
        String pesan = 'Login gagal. Periksa kembali data kamu.';
        if (e.code == 'user-not-found') {
          pesan = 'Akun belum terdaftar. Silakan buat akun terlebih dahulu.';
        } else if (e.code == 'wrong-password') {
          pesan = 'Kata sandi salah. Silakan coba lagi.';
        } else if (e.code == 'invalid-credential') {
          pesan = 'Akun belum terdaftar atau kata sandi salah.';
        } else if (e.code == 'invalid-email') {
          pesan = 'Format email tidak valid.';
        } else if (e.code == 'too-many-requests') {
          pesan = 'Terlalu banyak percobaan gagal. Coba beberapa saat lagi.';
        }
        setState(() {
          _errorMessage = pesan;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'Terjadi kesalahan. Silakan coba lagi.';
        });
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Future<void> _handleSocialLogin(String provider) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (provider == 'Google') {
        await _authService.signInWithGoogle();
      } else if (provider == 'Facebook') {
        await _authService.signInWithFacebook();
      }

      if (!mounted) return;

      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Pengguna tidak ditemukan.');
      }

      final onboardingCompleted = await UserService().isOnboardingCompleted(
        user.uid,
      );

      if (!mounted) return;

      if (!onboardingCompleted) {
        await showUntalkOnboarding(context);

        if (!mounted) return;
      }

      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Gagal login $provider: ${e.message}';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Login $provider dibatalkan atau gagal.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildSocialPill({
    required String label,
    required Widget icon,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: _isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasError = _errorMessage != null;
    final savedAccounts = _getSavedAccounts();

    final Widget formPanel = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 44),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFAB1FCA).withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.isSwitchAccount ? 'Ganti Akun' : 'Masuk ke Akun',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.isSwitchAccount
                  ? 'Pilih akun tersimpan atau masukkan akun lain'
                  : 'Masukkan email dan kata sandi untuk melanjutkan',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),

            // Daftar Akun yang Pernah Dibuat / Login di Perangkat
            if (savedAccounts.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Akun yang Pernah Login',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: savedAccounts.map((acc) {
                  final email = acc['email']?.toString() ?? '';
                  final rawName = acc['name']?.toString() ?? '';
                  final name = rawName.isNotEmpty ? rawName : email;
                  final isSelected = _emailController.text.trim() == email;

                  return InkWell(
                    onTap: () {
                      setState(() {
                        _emailController.text = email;
                        _errorMessage = null;
                      });
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFFAB1FCA).withValues(alpha: 0.14)
                            : const Color(0xFFF8F6FB),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFFAB1FCA)
                              : Colors.grey.shade300,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 11,
                            backgroundColor: const Color(0xFFAB1FCA),
                            child: Text(
                              name.isNotEmpty ? name[0].toUpperCase() : 'U',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                ),
                              ),
                              Text(
                                email,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 20),

            const Text(
              'Email',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) {
                if (_errorMessage != null) {
                  setState(() => _errorMessage = null);
                }
              },
              decoration: InputDecoration(
                hintText: 'email@domain.com',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                prefixIcon: Icon(
                  Icons.mail_outline_rounded,
                  color: hasError ? Colors.red.shade600 : Colors.grey.shade700,
                  size: 20,
                ),
                filled: true,
                fillColor: const Color(0xFFF8F6FB),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: hasError
                        ? Colors.red.shade400
                        : Colors.grey.shade200,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: hasError
                        ? Colors.red.shade400
                        : Colors.grey.shade200,
                    width: hasError ? 1.4 : 1.0,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: hasError
                        ? Colors.red.shade600
                        : const Color(0xFFAB1FCA),
                    width: 1.4,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Masukkan email';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Label & Input Password
            const Text(
              'Kata Sandi',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _passwordController,
              obscureText: !_isPasswordVisible,
              onChanged: (_) {
                if (_errorMessage != null) {
                  setState(() => _errorMessage = null);
                }
              },
              decoration: InputDecoration(
                hintText: 'Kata Sandi',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                prefixIcon: Icon(
                  Icons.lock_outline_rounded,
                  color: hasError ? Colors.red.shade600 : Colors.grey.shade700,
                  size: 20,
                ),
                filled: true,
                fillColor: const Color(0xFFF8F6FB),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: hasError
                        ? Colors.red.shade400
                        : Colors.grey.shade200,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: hasError
                        ? Colors.red.shade400
                        : Colors.grey.shade200,
                    width: hasError ? 1.4 : 1.0,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: hasError
                        ? Colors.red.shade600
                        : const Color(0xFFAB1FCA),
                    width: 1.4,
                  ),
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _isPasswordVisible
                        ? Icons.visibility
                        : Icons.visibility_off,
                    color: Colors.black87,
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() {
                      _isPasswordVisible = !_isPasswordVisible;
                    });
                  },
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Masukkan kata sandi';
                }
                if (value.length < 6) {
                  return 'Kata sandi minimal 6 karakter';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _rememberMe,
                    activeColor: const Color(0xFFAB1FCA),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    onChanged: (val) {
                      setState(() {
                        _rememberMe = val ?? true;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Ingat saya',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ForgotPassword(),
                      ),
                    );
                  },
                  child: const Text(
                    'Lupa kata sandi?',
                    style: TextStyle(
                      color: Color(0xFFAB1FCA),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),

            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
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
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),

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
                onPressed: _isLoading ? null : _handleLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Masuk',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(child: Divider(color: Colors.grey.shade300)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'atau',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  ),
                ),
                Expanded(child: Divider(color: Colors.grey.shade300)),
              ],
            ),
            const SizedBox(height: 18),

            // Tombol Sosmed Pill (Google & Facebook)
            Row(
              children: [
                _buildSocialPill(
                  label: 'Google',
                  icon: const Text(
                    'G',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: Color(0xFFEA4335),
                    ),
                  ),
                  onTap: () => _handleSocialLogin('Google'),
                ),
                const SizedBox(width: 12),
                _buildSocialPill(
                  label: 'Facebook',
                  icon: const Icon(
                    Icons.facebook,
                    color: Color(0xFF1877F2),
                    size: 21,
                  ),
                  onTap: () => _handleSocialLogin('Facebook'),
                ),
              ],
            ),
            const SizedBox(height: 22),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Belum punya akun? ',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13.5),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RegisterScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'Buat Akun',
                    style: TextStyle(
                      color: Color(0xFFAB1FCA),
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const Positioned.fill(child: AnimatedAuthBackground()),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: AnimatedBuilder(
                      animation: _glideAnimation,
                      builder: (context, child) {
                        final t = _glideAnimation.value.clamp(0.0, 1.0);
                        final double logoToFormGap = 75.0 * (1.0 - t) + 16.0;
                        final double logoSize = 54.0 - (6.0 * t);

                        return Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (widget.isSwitchAccount)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    left: 12,
                                    top: 6,
                                  ),
                                  child: IconButton(
                                    onPressed: () => Navigator.pop(context),
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.arrow_back_ios_new_rounded,
                                      color: Colors.black87,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              )
                            else
                              SizedBox(height: 24.0 + (12.0 * t)),

                            // Logo Tulisan UNTALK
                            ShaderMask(
                              blendMode: BlendMode.srcIn,
                              shaderCallback: (bounds) =>
                                  const LinearGradient(
                                    colors: [
                                      Color(0xFFAB1FCA),
                                      Color(0xFFF87572),
                                    ],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ).createShader(
                                    Rect.fromLTWH(
                                      0,
                                      0,
                                      bounds.width,
                                      bounds.height,
                                    ),
                                  ),
                              child: Text(
                                'UNTALK',
                                style: TextStyle(
                                  fontFamily: 'Billabong',
                                  fontSize: logoSize,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.5,
                                  shadows: const [
                                    Shadow(
                                      offset: Offset(0.8, 0.8),
                                      blurRadius: 0,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            SizedBox(height: logoToFormGap),
                            child!,
                          ],
                        );
                      },
                      child: formPanel,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
