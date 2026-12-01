import 'dart:async';
import 'dart:math' as math;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  
  // Animasi untuk masing-masing huruf U-N-T-A-L-K (6 huruf)
  final List<Animation<double>> _letterScales = [];
  final List<Animation<double>> _letterYOffsets = [];
  final List<Animation<double>> _letterFades = [];

  // Animasi untuk partikel sparkles (percikan kecil)
  late final Animation<double> _sparkleAnimation;

  // Animasi untuk garis bawah gradasi
  late final Animation<double> _lineWidthAnimation;

  // Nama aplikasi dipisahkan agar bisa dianimasikan per huruf
  final List<String> _letters = ['U', 'N', 'T', 'A', 'L', 'K'];

  Timer? _navTimer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    // 1. Membuat animasi beruntun (Staggered) per huruf
    const int count = 6;
    for (int i = 0; i < count; i++) {
      // Waktu mulai & selesai animasi tiap huruf (selisih 0.08 detik)
      final double start = (i * 0.08).clamp(0.0, 0.4);
      final double end = (start + 0.45).clamp(0.0, 0.85);

      _letterFades.add(
        Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(start, end - 0.1, curve: Curves.easeOut),
          ),
        ),
      );

      _letterScales.add(
        Tween<double>(begin: 0.2, end: 1.0).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(start, end, curve: Curves.elasticOut),
          ),
        ),
      );

      _letterYOffsets.add(
        Tween<double>(begin: -80.0, end: 0.0).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(start, end, curve: Curves.elasticOut),
          ),
        ),
      );
    }

    // 2. Animasi partikel (sparkles) saat huruf-huruf mulai lengkap
    _sparkleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.4, 0.95, curve: Curves.easeOutBack),
      ),
    );

    // 3. Animasi garis bawah gradasi (mulai di tengah jalan)
    _lineWidthAnimation = Tween<double>(begin: 0.0, end: 160.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 0.95, curve: Curves.fastOutSlowIn),
      ),
    );

    // Jalankan seluruh rangkaian animasi
    _controller.forward();

    // Berpindah ke halaman Login / Home setelah 3 detik
    _navTimer = Timer(const Duration(milliseconds: 3000), _goToNextScreen);
  }

  void _goToNextScreen() {
    if (!mounted) return;

    final isLoggedIn = FirebaseAuth.instance.currentUser != null;
    final Widget nextPage =
        isLoggedIn ? const MainShell() : const LoginScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 650),
        pageBuilder: (_, __, ___) => nextPage,
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Background Glow Lembut (Kiri Atas & Kanan Bawah)
          Positioned(
            top: -90,
            left: -90,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFAB1FCA).withValues(alpha: 0.12),
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            right: -80,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFF87572).withValues(alpha: 0.14),
              ),
            ),
          ),

          // Area Tengah (Animasi Huruf & Garis & Partikel)
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    // Partikel Sparkles (Kilatan Letupan Kecil di Sekitar Teks)
                    AnimatedBuilder(
                      animation: _sparkleAnimation,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _sparkleAnimation.value,
                          child: Transform.scale(
                            scale: _sparkleAnimation.value,
                            child: const _SparklesPainter(),
                          ),
                        );
                      },
                    ),

                    // Tulisan UNTALK berantai/cascading
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(_letters.length, (index) {
                        return AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) {
                            return Opacity(
                              opacity: _letterFades[index].value,
                              child: Transform.translate(
                                offset: Offset(0, _letterYOffsets[index].value),
                                child: Transform.scale(
                                  scale: _letterScales[index].value,
                                  child: ShaderMask(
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
                                          Rect.fromLTWH(0, 0, bounds.width, bounds.height),
                                        ),
                                    child: Text(
                                      _letters[index],
                                      style: const TextStyle(
                                        fontFamily: 'Billabong',
                                        fontSize: 66,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.0,
                                        shadows: [
                                          Shadow(
                                            offset: Offset(0.5, 0.5),
                                            blurRadius: 0,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Garis bawah gradasi yang memanjang dari tengah
                AnimatedBuilder(
                  animation: _lineWidthAnimation,
                  builder: (context, child) {
                    return Container(
                      height: 4.5,
                      width: _lineWidthAnimation.value,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFAB1FCA),
                            Color(0xFFF87572),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF87572).withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Custom Painter untuk letupan partikel kilatan agar layar nampak hidup
class _SparklesPainter extends StatelessWidget {
  const _SparklesPainter();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(260, 100),
      painter: _SparkleArt(),
    );
  }
}

class _SparkleArt extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final r = math.Random(12); // Supaya posisi percikan tidak acak bergoyang-goyang

    final colors = [
      const Color(0xFFAB1FCA),
      const Color(0xFFF87572),
      Colors.orange,
    ];

    for (int i = 0; i < 18; i++) {
      paint.color = colors[i % colors.length];
      final angle = r.nextDouble() * 2 * math.pi;
      // Membentuk pancaran lingkaran partikel ke luar
      final radius = 50 + r.nextDouble() * 55;
      final x = size.width / 2 + math.cos(angle) * radius;
      final y = size.height / 2 + math.sin(angle) * radius - 15;

      final pSize = 2 + r.nextDouble() * 4.5;
      
      // Menggambar bentuk sparkling bintang & lingkaran mini
      if (i % 2 == 0) {
        final path = Path();
        path.moveTo(x, y - pSize);
        path.quadraticBezierTo(x, y, x + pSize, y);
        path.quadraticBezierTo(x, y, x, y + pSize);
        path.quadraticBezierTo(x, y, x - pSize, y);
        path.quadraticBezierTo(x, y, x, y - pSize);
        canvas.drawPath(path, paint);
      } else {
        canvas.drawCircle(Offset(x, y), pSize / 1.5, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}