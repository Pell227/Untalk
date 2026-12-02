import 'package:flutter/material.dart';

/// A clapperboard icon (outline or filled) whose top stick "claps" like an
/// old film set: it lifts up, holds for a beat, snaps shut, and bounces once.
///
/// The animation starts each time [play] changes from false to true
/// (i.e. when the Reels tab becomes active).
class ClapperboardIcon extends StatefulWidget {
  final Color color;
  final bool filled; // true = solid icon (active), false = outline (inactive)
  final bool play;
  final double size;

  const ClapperboardIcon({
    super.key,
    required this.color,
    required this.filled,
    required this.play,
    this.size = 27,
  });

  @override
  State<ClapperboardIcon> createState() => _ClapperboardIconState();
}

class _ClapperboardIconState extends State<ClapperboardIcon>
    with SingleTickerProviderStateMixin {
  // How far the stick lifts, in radians (negative = counter-clockwise = up).
  static const double _openAngle = -0.55;

  late final AnimationController _controller;
  late final Animation<double> _angle;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800), // total length
    );

    _angle = TweenSequence<double>([
      // 1. lift the stick open
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: _openAngle)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 30,
      ),
      // 2. hold it open for a beat
      TweenSequenceItem(tween: ConstantTween(_openAngle), weight: 16),
      // 3. CLAP: snap shut fast
      TweenSequenceItem(
        tween: Tween(begin: _openAngle, end: 0.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 9,
      ),
      // 4. small rebound
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: -0.14)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 8,
      ),
      // 5. settle shut
      TweenSequenceItem(
        tween: Tween(begin: -0.14, end: 0.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 8,
      ),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(ClapperboardIcon oldWidget) {
    super.didUpdateWidget(oldWidget);

    final becameActive = !oldWidget.play && widget.play;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    if (becameActive && !reduceMotion) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _angle,
        builder: (context, _) {
          return CustomPaint(
            painter: _ClapperPainter(
              color: widget.color,
              filled: widget.filled,
              angle: _angle.value,
            ),
          );
        },
      ),
    );
  }
}

/// Draws the clapperboard on a 24x24 grid (scaled to the widget size).
class _ClapperPainter extends CustomPainter {
  final Color color;
  final bool filled;
  final double angle;

  _ClapperPainter({
    required this.color,
    required this.filled,
    required this.angle,
  });

  // Geometry (24x24 grid)
  static const double _left = 3.2;
  static const double _right = 20.8;
  static const double _stickTop = 3.6;
  static const double _stickBottom = 7.2; // also the hinge height
  static const double _bodyTop = 9.2;
  static const double _bodyBottom = 20.2;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);

    final fill = Paint()
      ..color = color
      ..isAntiAlias = true;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    final clear = Paint()..blendMode = BlendMode.clear;

    // Large bounds so the lifted stick isn't clipped by the layer.
    canvas.saveLayer(const Rect.fromLTWH(-12, -12, 48, 48), Paint());

    // --- Body -------------------------------------------------------------
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTRB(_left, _bodyTop, _right, _bodyBottom),
      const Radius.circular(1.8),
    );
    canvas.drawRRect(body, filled ? fill : stroke);

    // --- Stick (rotates around its left end, like a hinge) -----------------
    canvas.save();
    canvas.translate(_left, _stickBottom);
    canvas.rotate(angle);
    canvas.translate(-_left, -_stickBottom);

    final stick = RRect.fromRectAndRadius(
      const Rect.fromLTRB(_left, _stickTop, _right, _stickBottom),
      const Radius.circular(1.2),
    );
    canvas.drawRRect(stick, filled ? fill : stroke);

    // Diagonal stripes on the stick.
    for (final x in const [5.4, 9.0, 12.6, 16.2]) {
      final stripe = Path()
        ..moveTo(x, _stickBottom)
        ..lineTo(x + 1.7, _stickBottom)
        ..lineTo(x + 3.3, _stickTop)
        ..lineTo(x + 1.6, _stickTop)
        ..close();
      // Filled icon: cut the stripes out. Outline icon: draw them solid.
      canvas.drawPath(stripe, filled ? clear : fill);
    }

    canvas.restore();
    canvas.restore(); // end saveLayer
  }

  @override
  bool shouldRepaint(_ClapperPainter old) =>
      old.color != color || old.filled != filled || old.angle != angle;
}