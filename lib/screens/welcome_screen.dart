import 'package:flutter/material.dart';

import 'flight_loading_screen.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _openWithFlightLoading(
    BuildContext context, {
    required Widget targetPage,
    required String title,
    required String subtitle,
  }) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, __, ___) => FlightLoadingScreen(
          destination: targetPage,
          title: title,
          subtitle: subtitle,
        ),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFAB1FCA),
              Color(0xFFF87572),
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Bagian Atas: Ilustrasi 3 Chat Bubble Karakter
              Expanded(
                flex: 56,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 12.0,
                  ),
                  child: Center(
                    child: CustomPaint(
                      size: const Size(310, 310),
                      painter: _UntalkChatIllustrationPainter(),
                    ),
                  ),
                ),
              ),

              // Bagian Bawah: Kartu Putih Membulat (WELCOME TO UNTALK + Pill Buttons)
              Expanded(
                flex: 44,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(28, 36, 28, 32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(34),
                    ),
                    border: Border.all(
                      color: Colors.black87,
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 16,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'WELCOME TO',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: Colors.black,
                          letterSpacing: 0.5,
                          height: 1.15,
                        ),
                      ),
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
                        child: const Text(
                          'UNTALK',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                            height: 1.15,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Bagikan momen, cerita, dan terhubung lebih dekat dengan temanmu.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Colors.grey.shade600,
                          height: 1.4,
                        ),
                      ),

                      const Spacer(),

                      // Tombol Pill Ganda: SIGN IN (Gradasi) & SIGN UP (Abu-abu)
                      Container(
                        height: 54,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD9D9D9),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          children: [
                            // Tombol SIGN IN (Gradasi #AB1FCA -> #F87572)
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _openWithFlightLoading(
                                  context,
                                  targetPage: const LoginScreen(playIntro: false),
                                  title: 'Ready to Connect',
                                  subtitle:
                                      'Menyiapkan halaman masuk akun UNTALK\nuntukmu sekarang...',
                                ),
                                child: Container(
                                  height: 54,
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
                                            .withValues(alpha: 0.35),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: const Text(
                                    'SIGN IN',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // Tombol SIGN UP (Abu-abu)
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _openWithFlightLoading(
                                  context,
                                  targetPage: const RegisterScreen(),
                                  title: 'Create Your Space',
                                  subtitle:
                                      'Menyiapkan halaman pendaftaran akun baru\ndi UNTALK...',
                                ),
                                child: Container(
                                  height: 54,
                                  alignment: Alignment.center,
                                  child: const Text(
                                    'SIGN UP',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _UntalkChatIllustrationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bubbleFill = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final bubbleBorder = Paint()
      ..color = const Color(0xFFAB1FCA).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;

    final ink = Paint()
      ..color = const Color(0xFF1A1A24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final hairFill = Paint()
      ..color = const Color(0xFF1A1A24)
      ..style = PaintingStyle.fill;

    // 1. Bubble Kanan Atas
    final topBubble = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.36, h * 0.04, w * 0.48, h * 0.33),
      const Radius.circular(24),
    );
    canvas.drawRRect(topBubble, bubbleFill);
    canvas.drawRRect(topBubble, bubbleBorder);

    // Ekor bubble kanan atas
    final topTail = Path()
      ..moveTo(w * 0.68, h * 0.37)
      ..lineTo(w * 0.62, h * 0.46)
      ..lineTo(w * 0.76, h * 0.37)
      ..close();
    canvas.drawPath(topTail, bubbleFill);

    // Karakter 1 (Kanan Atas)
    canvas.drawCircle(Offset(w * 0.65, h * 0.19), w * 0.075, ink);
    final hair1 = Path()
      ..addArc(
        Rect.fromCircle(center: Offset(w * 0.65, h * 0.175), radius: w * 0.082),
        3.0,
        3.3,
      );
    canvas.drawPath(hair1, hairFill);
    canvas.drawCircle(Offset(w * 0.625, h * 0.185), 2.2, hairFill);
    canvas.drawCircle(Offset(w * 0.67, h * 0.185), 2.2, hairFill);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.648, h * 0.21),
        width: 14,
        height: 10,
      ),
      0.2,
      2.7,
      false,
      ink,
    );
    canvas.drawArc(
      Rect.fromLTWH(w * 0.53, h * 0.28, w * 0.24, h * 0.16),
      3.14,
      3.14,
      false,
      ink,
    );

    // 2. Bubble Kiri Tengah
    final leftBubble = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.04, h * 0.24, w * 0.54, h * 0.56),
      const Radius.circular(28),
    );
    canvas.drawRRect(leftBubble, bubbleFill);
    canvas.drawRRect(leftBubble, bubbleBorder);

    // Ekor bubble kiri tengah
    final leftTail = Path()
      ..moveTo(w * 0.58, h * 0.62)
      ..lineTo(w * 0.67, h * 0.56)
      ..lineTo(w * 0.58, h * 0.70)
      ..close();
    canvas.drawPath(leftTail, bubbleFill);

    // Baju Karakter 2 (Gradasi Ungu-Coral)
    final shirt2 = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFAB1FCA), Color(0xFFF87572)],
      ).createShader(Rect.fromLTWH(w * 0.08, h * 0.60, w * 0.44, h * 0.20))
      ..style = PaintingStyle.fill;
    final shirtPath2 = Path()
      ..moveTo(w * 0.09, h * 0.79)
      ..quadraticBezierTo(w * 0.12, h * 0.62, w * 0.30, h * 0.62)
      ..quadraticBezierTo(w * 0.48, h * 0.62, w * 0.51, h * 0.79)
      ..close();
    canvas.drawPath(shirtPath2, shirt2);
    canvas.drawPath(shirtPath2, ink);

    // Kepala & Rambut Karakter 2
    canvas.drawCircle(Offset(w * 0.31, h * 0.47), w * 0.095, bubbleFill);
    canvas.drawCircle(Offset(w * 0.31, h * 0.47), w * 0.095, ink);
    final hair2 = Path()
      ..moveTo(w * 0.20, h * 0.52)
      ..quadraticBezierTo(w * 0.17, h * 0.33, w * 0.32, h * 0.34)
      ..quadraticBezierTo(w * 0.45, h * 0.35, w * 0.42, h * 0.50);
    canvas.drawPath(hair2, ink);
    canvas.drawCircle(Offset(w * 0.33, h * 0.46), 2.5, hairFill);
    canvas.drawCircle(Offset(w * 0.38, h * 0.46), 2.5, hairFill);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.355, h * 0.495),
        width: 16,
        height: 12,
      ),
      0.1,
      2.9,
      false,
      ink,
    );

    // 3. Bubble Kanan Bawah
    final rightBubble = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.52, h * 0.45, w * 0.44, h * 0.46),
      const Radius.circular(24),
    );
    canvas.drawRRect(rightBubble, bubbleFill);
    canvas.drawRRect(rightBubble, bubbleBorder);

    // Ekor bubble kanan bawah
    final rightTail = Path()
      ..moveTo(w * 0.52, h * 0.56)
      ..lineTo(w * 0.43, h * 0.59)
      ..lineTo(w * 0.52, h * 0.64)
      ..close();
    canvas.drawPath(rightTail, bubbleFill);

    // Karakter 3 (Kanan Bawah)
    canvas.drawCircle(Offset(w * 0.75, h * 0.63), w * 0.082, ink);
    final hair3 = Path()
      ..addArc(
        Rect.fromCircle(center: Offset(w * 0.75, h * 0.61), radius: w * 0.088),
        3.1,
        3.2,
      );
    canvas.drawPath(hair3, hairFill);
    canvas.drawCircle(Offset(w * 0.72, h * 0.625), 2.2, hairFill);
    canvas.drawCircle(Offset(w * 0.765, h * 0.625), 2.2, hairFill);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.742, h * 0.655),
        width: 14,
        height: 10,
      ),
      0.2,
      2.7,
      false,
      ink,
    );
    final jacket3 = Path()
      ..moveTo(w * 0.58, h * 0.90)
      ..quadraticBezierTo(w * 0.60, h * 0.75, w * 0.75, h * 0.75)
      ..quadraticBezierTo(w * 0.90, h * 0.75, w * 0.92, h * 0.90);
    canvas.drawPath(jacket3, ink);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}