import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

class FlightLoadingScreen extends StatefulWidget {
  final Widget destination;
  final String title;
  final String subtitle;

  const FlightLoadingScreen({
    super.key,
    required this.destination,
    this.title = 'Taking Off...',
    this.subtitle = 'Menyiapkan halaman berikutnya\nuntukmu di UNTALK...',
  });

  @override
  State<FlightLoadingScreen> createState() => _FlightLoadingScreenState();
}

class _FlightLoadingScreenState extends State<FlightLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flightController;
  Timer? _redirectTimer;

  @override
  void initState() {
    super.initState();
    _flightController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _redirectTimer = Timer(const Duration(milliseconds: 2200), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (_, __, ___) => widget.destination,
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    });
  }

  @override
  void dispose() {
    _redirectTimer?.cancel();
    _flightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Bingkai Oval / Stadium berisi Animasi Pesawat & Awan
                ClipRRect(
                  borderRadius: BorderRadius.circular(130),
                  child: SizedBox(
                    width: 245,
                    height: 365,
                    child: AnimatedBuilder(
                      animation: _flightController,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _FlightIllustrationPainter(
                            progress: _flightController.value,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 36),

                // Judul Tebal di Bawah Oval
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 10),

                // Subjudul Deskripsi
                Text(
                  widget.subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Colors.grey.shade700,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 28),

                // Indikator Loading Garis Gradasi UNTALK
                SizedBox(
                  width: 140,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: AnimatedBuilder(
                      animation: _flightController,
                      builder: (context, _) {
                        return LinearProgressIndicator(
                          value: _flightController.value,
                          minHeight: 5,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFFAB1FCA),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FlightIllustrationPainter extends CustomPainter {
  final double progress;

  _FlightIllustrationPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Background Langit Lembut bernuansa UNTALK (#AB1FCA & #F87572)
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF8EC5FC),
          const Color(0xFFAB1FCA).withValues(alpha: 0.26),
          const Color(0xFFF87572).withValues(alpha: 0.24),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Awan-awan lembut yang bergerak pelan ke kiri
    final cloudShift = progress * 45.0;
    _drawCloud(canvas, Offset(w * 0.20 - cloudShift * 0.6, h * 0.22), 1.0);
    _drawCloud(canvas, Offset(w * 0.85 - cloudShift * 0.8, h * 0.34), 0.75);
    _drawCloud(canvas, Offset(w * 0.32 - cloudShift * 0.5, h * 0.64), 0.9);
    _drawCloud(canvas, Offset(w * 0.72 - cloudShift * 0.7, h * 0.82), 1.15);

    // 3. Pesawat Terbang Menanjak dengan Gerak Melayang Halus
    final hoverY = math.sin(progress * 2 * math.pi) * 6.0;
    final climbX = (progress - 0.5) * 14.0;

    canvas.save();
    canvas.translate(w * 0.52 + climbX, h * 0.47 + hoverY);
    canvas.rotate(-0.36); // Sudut pesawat menanjak ke kanan atas

    // Jejak angin halus di belakang pesawat
    final trailPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-135, -8), const Offset(-88, -8), trailPaint);
    canvas.drawLine(const Offset(-120, 14), const Offset(-78, 14), trailPaint);

    // Sayap Belakang (Atas)
    final upperWing = Path()
      ..moveTo(-18, -10)
      ..lineTo(-48, -56)
      ..lineTo(-26, -58)
      ..lineTo(14, -12)
      ..close();
    canvas.drawPath(upperWing, Paint()..color = const Color(0xFFB8C7D9));

    // Ekor Pesawat (Tail Fin)
    final tailFin = Path()
      ..moveTo(-64, -8)
      ..lineTo(-92, -44)
      ..lineTo(-74, -44)
      ..lineTo(-42, -10)
      ..close();
    canvas.drawPath(
      tailFin,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFAB1FCA), Color(0xFFF87572)],
        ).createShader(const Rect.fromLTWH(-92, -44, 50, 36)),
    );

    // Badan Pesawat Utama (Fuselage)
    final bodyPath = Path()
      ..moveTo(-84, 2)
      ..quadraticBezierTo(-45, -18, 56, -15)
      ..quadraticBezierTo(96, -13, 106, -1)
      ..quadraticBezierTo(96, 13, 52, 14)
      ..quadraticBezierTo(-42, 15, -84, 6)
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = const Color(0xFFF4F7FB));

    // Bayangan Bawah Badan Pesawat
    final bellyPath = Path()
      ..moveTo(-80, 4)
      ..quadraticBezierTo(-10, 6, 98, 2)
      ..quadraticBezierTo(88, 13, 50, 14)
      ..quadraticBezierTo(-42, 15, -80, 6)
      ..close();
    canvas.drawPath(bellyPath, Paint()..color = const Color(0xFFD5E0EC));

    // Garis Livery Gradasi UNTALK di Badan Pesawat
    final stripePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFAB1FCA), Color(0xFFF87572)],
      ).createShader(const Rect.fromLTWH(-70, -4, 150, 10))
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(-68, 2), const Offset(72, 1), stripePaint);

    // Kaca Kokpit
    final cockpit = Path()
      ..moveTo(74, -11)
      ..lineTo(92, -7)
      ..lineTo(86, -2)
      ..lineTo(72, -4)
      ..close();
    canvas.drawPath(cockpit, Paint()..color = const Color(0xFF232738));

    // Deretan Jendela Penumpang
    final windowPaint = Paint()..color = const Color(0xFF232738);
    for (double wx = -36; wx <= 54; wx += 11) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(wx, -4.5), width: 4.5, height: 5.5),
          const Radius.circular(2),
        ),
        windowPaint,
      );
    }

    // Sayap Depan (Bawah)
    final lowerWing = Path()
      ..moveTo(4, 6)
      ..lineTo(-42, 54)
      ..lineTo(-18, 56)
      ..lineTo(34, 8)
      ..close();
    canvas.drawPath(lowerWing, Paint()..color = const Color(0xFFE3ECF5));

    // Mesin Jet Depan
    final engine = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-12, 22, 32, 16),
      const Radius.circular(8),
    );
    canvas.drawRRect(engine, Paint()..color = const Color(0xFF9EB1C7));
    canvas.drawCircle(
      const Offset(20, 30),
      7.5,
      Paint()..color = const Color(0xFF232738),
    );

    canvas.restore();
  }

  void _drawCloud(Canvas canvas, Offset center, double scale) {
    final cloudPaint = Paint()
      ..color = const Color(0xFFF7F9EE).withValues(alpha: 0.92)
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);

    canvas.drawCircle(const Offset(-24, 6), 18, cloudPaint);
    canvas.drawCircle(const Offset(0, -4), 24, cloudPaint);
    canvas.drawCircle(const Offset(24, 5), 19, cloudPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-36, 2, 74, 22),
        const Radius.circular(12),
      ),
      cloudPaint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FlightIllustrationPainter oldDelegate) =>
      oldDelegate.progress != progress;
}