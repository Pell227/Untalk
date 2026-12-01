import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';
import '../birthday_picker.dart';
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
      setState(() => _isLoading = true);
      try {
        final email = _emailController.text.trim();
        final credential = await _authService.register(
          email,
          _passwordController.text.trim(),
        );

        await credential.user?.updateDisplayName(
          _fullNameController.text.trim(),
        );

        // Logout sementara agar sesi aktif baru tersimpan setelah verifikasi & login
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesan)),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Terjadi kesalahan: $e')),
        );
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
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
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
              prefixIcon: Icon(
                prefixIcon,
                color: Colors.grey.shade700,
                size: 20,
              ),
              filled: true,
              fillColor: Colors.white,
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
      backgroundColor: const Color(0xFFF9F6FC),
      body: SafeArea(
        bottom: false,
        child: AnimatedBuilder(
          animation: _glideAnimation,
          builder: (context, _) {
            final t = _glideAnimation.value.clamp(0.0, 1.0);

            final double logoToFormGap = 75.0 * (1.0 - t) + 12.0;
            final double logoSize = 52.0 - (6.0 * t);
            final double sheetRadius = 32.0 * (1.0 - t);
            final Color sheetColor = Color.lerp(
              const Color(0xFFF1E8F8),
              const Color(0xFFF9F6FC),
              t,
            )!;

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
                        SizedBox(height: 20.0 + (12.0 * t)),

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

                        // Panel Form Pendaftaran Membulat
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(24, 26, 24, 30),
                          decoration: BoxDecoration(
                            color: sheetColor,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(sheetRadius),
                            ),
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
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

                                const SizedBox(height: 20),

                                // Tombol Pill Gradasi Daftar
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
                                    onPressed:
                                        _isLoading ? null : _handleRegister,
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
                                            'Daftar',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // Footer Sudah Punya Akun
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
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
                                        Navigator.pop(context);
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
    );
  }
}