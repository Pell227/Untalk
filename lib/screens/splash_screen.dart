import 'dart:async';
import 'dart:math' as math;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import 'welcome_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  final List _letterScales = [];
  final List _letterYOffsets = [];
  final List _letterFades = [];

  late final Animation _sparkleAnimation;
  late final Animation _lineWidthAnimation;

  final List _letters = ['U', 'N', 'T', 'A', 'L', 'K'];

  Timer? _navTimer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    const int count = 6;
    for (int i = 0; i < count; i++) {
      final double start = (i * 0.08).clamp(0.0, 0.4);
      final double end = (start + 0.45).clamp(0.0, 0.85);

      _letterFades.add(
        Tween(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(start, end - 0.1, curve: Curves.easeOut),
          ),
        ),
      );

      _letterScales.add(
        Tween(begin: 0.2, end: 1.0).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(start, end, curve: Curves.elasticOut),
          ),
        ),
      );

      _letterYOffsets.add(
        Tween(begin: -80.0, end: 0.0).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(start, end, curve: Curves.elasticOut),
          ),
        ),
      );
    }

    _sparkleAnimation = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.4, 0.95, curve: Curves.easeOutBack),
      ),
    );

    _lineWidthAnimation = Tween(begin: 0.0, end: 160.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 0.95, curve: Curves.fastOutSlowIn),
      ),
    );

    _controller.forward();

    _navTimer = Timer(const Duration(milliseconds: 3000), _goToNextScreen);
  }

  Future<void> _goToNextScreen() async {
    if (!mounted) return;

    // Pastikan Firebase selesai membaca sesi login tersimpan di perangkat
    final User? savedUser = FirebaseAuth.instance.currentUser ??
        await FirebaseAuth.instance.authStateChanges().first;

    if (!mounted) return;

    // Jika masih ada sesi aktif (belum logout), langsung masuk ke Home (MainShell)
    final Widget nextPage =
        savedUser != null ? const MainShell() : const WelcomeScreen();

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
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedBuilder(
                      animation: _sparkleAnimation,
                      builder: (context, child) {
                        final double rawVal =
                            (_sparkleAnimation.value as num).toDouble();
                        return Opacity(
                          opacity: rawVal.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: rawVal,
                            child: const _SparklesPainter(),
                          ),
                        );
                      },
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(_letters.length, (index) {
                        return AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) {
                            final double fadeVal =
                                (_letterFades[index].value as num).toDouble();
                            final double yVal =
                                (_letterYOffsets[index].value as num)
                                    .toDouble();
                            final double scaleVal =
                                (_letterScales[index].value as num).toDouble();

                            return Opacity(
                              opacity: fadeVal.clamp(0.0, 1.0),
                              child: Transform.translate(
                                offset: Offset(0, yVal),
                                child: Transform.scale(
                                  scale: scaleVal,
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
                                          Rect.fromLTWH(
                                            0,
                                            0,
                                            bounds.width,
                                            bounds.height,
                                          ),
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
                AnimatedBuilder(
                  animation: _lineWidthAnimation,
                  builder: (context, child) {
                    final double widthVal =
                        (_lineWidthAnimation.value as num).toDouble();
                    return Container(
                      height: 4.5,
                      width: widthVal.clamp(0.0, 160.0),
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
    final r = math.Random(12);

    const colors = [
      Color(0xFFAB1FCA),
      Color(0xFFF87572),
      Colors.orange,
    ];

    for (int i = 0; i < 18; i++) {
      paint.color = colors[i % colors.length];
      final angle = r.nextDouble() * 2 * math.pi;
      final radius = 50 + r.nextDouble() * 55;
      final x = size.width / 2 + math.cos(angle) * radius;
      final y = size.height / 2 + math.sin(angle) * radius - 15;

      final pSize = 2 + r.nextDouble() * 4.5;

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