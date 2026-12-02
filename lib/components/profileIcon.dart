import 'package:flutter/material.dart';

class ProfileIcon extends StatefulWidget {
  final Color color;
  final bool filled;
  final bool play;
  final double size;

  const ProfileIcon({
    super.key,
    required this.color,
    required this.filled,
    required this.play,
    this.size = 27,
  });

  @override
  State<ProfileIcon> createState() => _ProfileIconState();
}

class _ProfileIconState extends State<ProfileIcon>
    with SingleTickerProviderStateMixin {
  static const double _dropFrom = -7.0;
  static const double _liftTo = -8.0;
  static const double _takeOffAngle = -0.4;

  late final AnimationController _controller;
  late final Animation<double> _dy;
  late final Animation<double> _angle;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _dy = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: _dropFrom, end: 0.0)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 14,
      ),
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 44),
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: _liftTo)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 28,
      ),
      TweenSequenceItem(tween: ConstantTween(_liftTo), weight: 14),
    ]).animate(_controller);

    _angle = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 58),
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: _takeOffAngle)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 28,
      ),
      TweenSequenceItem(tween: ConstantTween(_takeOffAngle), weight: 14),
    ]).animate(_controller);

    _opacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 14,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 44),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 28,
      ),
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 14),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(ProfileIcon oldWidget) {
    super.didUpdateWidget(oldWidget);

    final becameActive = !oldWidget.play && widget.play;
    final becameInactive = oldWidget.play && !widget.play;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    if (becameActive && !reduceMotion) {
      _controller.forward(from: 0);
    } else if (becameInactive) {
      _controller.reset();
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
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _ProfilePainter(
              color: widget.color,
              filled: widget.filled,
              glassesDy: _dy.value,
              glassesAngle: _angle.value,
              glassesOpacity: _opacity.value,
            ),
          );
        },
      ),
    );
  }
}

class _ProfilePainter extends CustomPainter {
  final Color color;
  final bool filled;
  final double glassesDy;
  final double glassesAngle;
  final double glassesOpacity;

  _ProfilePainter({
    required this.color,
    required this.filled,
    required this.glassesDy,
    required this.glassesAngle,
    required this.glassesOpacity,
  });

  static const Offset _headCenter = Offset(12, 7.6);
  static const double _headRadius = 3.8;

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

    canvas.saveLayer(const Rect.fromLTWH(-12, -12, 48, 48), Paint());

    canvas.drawCircle(_headCenter, _headRadius, filled ? fill : stroke);

    final body = Path()
      ..moveTo(4, 20.5)
      ..lineTo(4, 18.5)
      ..cubicTo(4, 16.0, 8.5, 14.3, 12, 14.3)
      ..cubicTo(15.5, 14.3, 20, 16.0, 20, 18.5)
      ..lineTo(20, 20.5)
      ..close();
    canvas.drawPath(body, filled ? fill : stroke);

    if (glassesOpacity > 0) {
      canvas.save();
      canvas.translate(0, glassesDy);
      canvas.translate(_headCenter.dx, _headCenter.dy);
      canvas.rotate(glassesAngle);
      canvas.translate(-_headCenter.dx, -_headCenter.dy);

      final glasses = _glassesPath();

      final gapAlpha = Colors.black.withValues(alpha: glassesOpacity);
      canvas.drawPath(
        glasses,
        Paint()
          ..blendMode = BlendMode.dstOut
          ..color = gapAlpha,
      );
      canvas.drawPath(
        glasses,
        Paint()
          ..blendMode = BlendMode.dstOut
          ..color = gapAlpha
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..strokeJoin = StrokeJoin.round,
      );

      canvas.drawPath(
        glasses,
        Paint()
          ..color = color.withValues(alpha: color.a * glassesOpacity)
          ..isAntiAlias = true,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  Path _glassesPath() {
    const lensTopRadius = Radius.circular(0.6);
    const lensBottomRadius = Radius.circular(1.5);

    RRect lens(double left, double right) => RRect.fromRectAndCorners(
          Rect.fromLTRB(left, 6.5, right, 8.7),
          topLeft: lensTopRadius,
          topRight: lensTopRadius,
          bottomLeft: lensBottomRadius,
          bottomRight: lensBottomRadius,
        );

    return Path()
      ..addRRect(lens(8.1, 11.7))
      ..addRRect(lens(12.3, 15.9))
      ..addRect(const Rect.fromLTRB(11.6, 6.7, 12.4, 7.4))
      ..addRect(const Rect.fromLTRB(7.3, 6.7, 8.2, 7.4))
      ..addRect(const Rect.fromLTRB(15.8, 6.7, 16.7, 7.4));
  }

  @override
  bool shouldRepaint(_ProfilePainter old) =>
      old.color != color ||
      old.filled != filled ||
      old.glassesDy != glassesDy ||
      old.glassesAngle != glassesAngle ||
      old.glassesOpacity != glassesOpacity;
}