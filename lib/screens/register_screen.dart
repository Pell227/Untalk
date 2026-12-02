import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';
import '../components/animated_auth_background.dart';
import '../birthday_picker.dart';
import 'login_screen.dart';
import 'verification_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();

  late final AnimationController _transitionController;
  late final Animation<double> _glideAnimation;

  bool _isPasswordVisible = false;
  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _selectedBirthday;

  @override
  void initState() {
    super.initState();
    _transitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );

    _glideAnimation = CurvedAnimation(
      parent: _transitionController,
      curve: Curves.easeInOutCubic,
    );

    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        _transitionController.forward();
      }
    });
  }

  @override
  void dispose() {
    _transitionController.dispose();
    _emailController.dispose();
    _fullNameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      try {
        final email = _emailController.text.trim();
        final credential = await _authService.register(
          email,
          _passwordController.text.trim(),
        );

        await credential.user?.updateDisplayName(
          _fullNameController.text.trim(),
        );

        await _authService.logout();

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => VerificationScreen(
              email: email,
              isFromRegister: true,
            ),
          ),
        );
      } on FirebaseAuthException catch (e) {
        if (!mounted) return;
        String pesan = 'Pendaftaran gagal. Coba lagi.';
        if (e.code == 'email-already-in-use') {
          pesan = 'Email sudah terdaftar. Gunakan email lain atau masuk.';
        } else if (e.code == 'invalid-email') {
          pesan = 'Format email tidak valid (Firebase memerlukan alamat email).';
        } else if (e.code == 'weak-password') {
          pesan = 'Kata sandi terlalu lemah (minimal 6 karakter).';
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

  Future<void> _handleSocialRegister(String provider) async {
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
      } else if (provider == 'X') {
        await _authService.signInWithX();
      }

      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal daftar dengan $provider: ${e.message}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Pendaftaran dengan $provider dibatalkan atau gagal.';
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
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabeledInput({
    required String label,
    required String hintText,
    required TextEditingController controller,
    required IconData prefixIcon,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            obscureText: isPassword && !_isPasswordVisible,
            keyboardType: keyboardType,
            onChanged: (_) {
              if (_errorMessage != null) {
                setState(() => _errorMessage = null);
              }
            },
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
              prefixIcon: Icon(
                prefixIcon,
                color: Colors.grey.shade700,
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
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFAB1FCA),
                  width: 1.4,
                ),
              ),
              suffixIcon: isPassword
                  ? IconButton(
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
                    )
                  : null,
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Masukkan $label';
              }
              if (isPassword && value.length < 6) {
                return 'Kata sandi minimal 6 karakter';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const Positioned.fill(
            child: AnimatedAuthBackground(),
          ),

          SafeArea(
            bottom: false,
            child: AnimatedBuilder(
              animation: _glideAnimation,
              builder: (context, _) {
                final t = _glideAnimation.value.clamp(0.0, 1.0);

                final double logoToFormGap = 75.0 * (1.0 - t) + 16.0;
                final double logoSize = 52.0 - (4.0 * t);

                return LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            SizedBox(height: 24.0 + (10.0 * t)),

                            // Logo Tulisan UNTALK yang meluncur turun menuju form
                            ShaderMask(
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

                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(24, 26, 24, 30),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(34),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFAB1FCA)
                                        .withValues(alpha: 0.12),
                                    blurRadius: 24,
                                    offset: const Offset(0, -6),
                                  ),
                                ],
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const Text(
                                      'Buat Akun Baru',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.black,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Daftar untuk melihat foto dan video dari temanmu',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                    const SizedBox(height: 22),

                                    _buildLabeledInput(
                                      label: 'Email',
                                      hintText: 'email@domain.com',
                                      controller: _emailController,
                                      prefixIcon: Icons.mail_outline_rounded,
                                      keyboardType: TextInputType.emailAddress,
                                    ),
                                    _buildLabeledInput(
                                      label: 'Nama Lengkap',
                                      hintText: 'Masukkan nama lengkap',
                                      controller: _fullNameController,
                                      prefixIcon: Icons.badge_outlined,
                                    ),
                                    _buildLabeledInput(
                                      label: 'Nama Pengguna (Username)',
                                      hintText: 'username',
                                      controller: _usernameController,
                                      prefixIcon: Icons.alternate_email_rounded,
                                    ),
                                    _buildLabeledInput(
                                      label: 'Kata Sandi',
                                      hintText: 'Minimal 6 karakter',
                                      controller: _passwordController,
                                      prefixIcon: Icons.lock_outline_rounded,
                                      isPassword: true,
                                    ),

                                    BirthdayPicker(
                                      onDateSelected: (date) {
                                        setState(() {
                                          _selectedBirthday = date;
                                        });
                                      },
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
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: Colors.red.shade400,
                                            width: 1.2,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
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
                                          colors: [
                                            Color(0xFFAB1FCA),
                                            Color(0xFFF87572),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(30),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFFAB1FCA)
                                                .withValues(alpha: 0.3),
                                            blurRadius: 12,
                                            offset: const Offset(0, 5),
                                          ),
                                        ],
                                      ),
                                      child: ElevatedButton(
                                        onPressed: _isLoading
                                            ? null
                                            : _handleRegister,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.transparent,
                                          shadowColor: Colors.transparent,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(30),
                                          ),
                                        ),
                                        child: _isLoading
                                            ? const SizedBox(
                                                width: 22,
                                                height: 22,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2.5,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : const Text(
                                                'Daftar',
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
                                        Expanded(
                                          child: Divider(
                                            color: Colors.grey.shade300,
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                          child: Text(
                                            'atau',
                                            style: TextStyle(
                                              color: Colors.grey.shade500,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Divider(
                                            color: Colors.grey.shade300,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 18),

                                    Row(
                                      children: [
                                        _buildSocialPill(
                                          label: 'Google',
                                          icon: const Text(
                                            'G',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 17,
                                              color: Color(0xFFEA4335),
                                            ),
                                          ),
                                          onTap: () =>
                                              _handleSocialRegister('Google'),
                                        ),
                                        const SizedBox(width: 10),
                                        _buildSocialPill(
                                          label: 'Facebook',
                                          icon: const Icon(
                                            Icons.facebook,
                                            color: Color(0xFF1877F2),
                                            size: 20,
                                          ),
                                          onTap: () =>
                                              _handleSocialRegister('Facebook'),
                                        ),
                                        const SizedBox(width: 10),
                                        _buildSocialPill(
                                          label: 'X',
                                          icon: const Text(
                                            '𝕏',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 16,
                                              color: Colors.black,
                                            ),
                                          ),
                                          onTap: () =>
                                              _handleSocialRegister('X'),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 24),

                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Sudah punya akun? ',
                                          style: TextStyle(
                                            color: Colors.grey.shade700,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () {
                                            if (Navigator.canPop(context)) {
                                              Navigator.pop(context);
                                            } else {
                                              Navigator.pushReplacement(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      const LoginScreen(
                                                    playIntro: false,
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                          child: const Text(
                                            'Masuk',
                                            style: TextStyle(
                                              color: Color(0xFFAB1FCA),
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
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}