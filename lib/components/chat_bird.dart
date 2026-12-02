import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

class ChatBird extends StatefulWidget {
  static const double designWidth = 54;
  static const double designHeight = 44;

  static const double bodyCenterX = 34;

  final int unreadCount;
  final double scale;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const ChatBird({
    super.key,
    required this.unreadCount,
    this.scale = 1,
    this.onTap,
    this.onLongPress,
  });

  @override
  State<ChatBird> createState() => _ChatBirdState();
}

class _ChatBirdState extends State<ChatBird> with TickerProviderStateMixin {
  late final AnimationController _idle;
  late final AnimationController _chirp;

  late final Animation<double> _hop;
  late final Animation<double> _beak;
  late final Animation<double> _tilt;
  late final Animation<double> _arcs;
  late final Animation<double> _pop;

  @override
  void initState() {
    super.initState();

    _idle = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _chirp = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _hop = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 4.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 18,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 4.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 22,
      ),
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 60),
    ]).animate(_chirp);

    _beak = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 10),
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 12,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 10),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 14,
      ),
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 54),
    ]).animate(_chirp);

    _tilt = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: -0.12)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 20,
      ),
      TweenSequenceItem(tween: ConstantTween(-0.12), weight: 18),
      TweenSequenceItem(
        tween: Tween(begin: -0.12, end: 0.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 17,
      ),
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 45),
    ]).animate(_chirp);

    _arcs = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 12),
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 88,
      ),
    ]).animate(_chirp);

    _pop = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 10),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.4)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 12,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.4, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 18,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 60),
    ]).animate(_chirp);

    if (widget.unreadCount > 0) {
      Future<void>.delayed(const Duration(milliseconds: 700), () {
        if (mounted) _chirpNow();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _idle.stop();
    } else if (!_idle.isAnimating) {
      _idle.repeat();
    }
  }

  @override
  void didUpdateWidget(ChatBird oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.unreadCount > oldWidget.unreadCount) _chirpNow();
  }

  void _chirpNow() {
    if (MediaQuery.of(context).disableAnimations) return;
    _chirp.forward(from: 0);
  }

  @override
  void dispose() {
    _idle.dispose();
    _chirp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scale;
    final count = widget.unreadCount;
    final ringColor = Theme.of(context).cardColor;

    return Semantics(
      button: true,
      label: count > 0 ? 'Chats, $count unread messages' : 'Chats',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: RepaintBoundary(
          child: SizedBox(
            width: ChatBird.designWidth * s,
            height: ChatBird.designHeight * s,
            child: AnimatedBuilder(
              animation: Listenable.merge([_idle, _chirp]),
              builder: (context, _) {
                final idleT = _idle.value;
                final chirpT = _chirp.value;

                final breathe = math.sin(idleT * 2 * math.pi) * 0.35;
                final blinkDistance = (idleT - 0.85).abs();
                final blink =
                    blinkDistance < 0.04 ? 1 - blinkDistance / 0.04 : 0.0;

                final wing = (chirpT > 0.08 && chirpT < 0.6)
                    ? math.sin(chirpT * math.pi * 10) * 0.15
                    : 0.0;

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CustomPaint(
                      size: Size(
                        ChatBird.designWidth * s,
                        ChatBird.designHeight * s,
                      ),
                      painter: _BirdPainter(
                        scale: s,
                        breathe: breathe,
                        blink: blink,
                        hop: _hop.value,
                        tilt: _tilt.value,
                        beakOpen: _beak.value,
                        arcs: _arcs.value,
                        wing: wing,
                      ),
                    ),
                    if (count > 0)
                      Positioned(
                        left: 44 * s - 9,
                        top: (19 - _hop.value) * s - 9,
                        child: Transform.scale(
                          scale: _pop.value,
                          child: _CountBadge(count: count, ringColor: ringColor),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Same look as the badges on the nav bar.
class _CountBadge extends StatelessWidget {
  final int count;
  final Color ringColor;
  const _CountBadge({required this.count, required this.ringColor});

  @override
  Widget build(BuildContext context) {
    final text = count > 99 ? '99+' : '$count';

    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE41E3F),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ringColor, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          height: 1.1,
        ),
      ),
    );
  }
}

/// Draws the bird on a 54x44 grid (scaled to the widget size).
/// The bird is drawn facing left, feet on the bottom edge of the grid.
class _BirdPainter extends CustomPainter {
  final double scale;
  final double breathe;
  final double blink;
  final double hop;
  final double tilt;
  final double beakOpen;
  final double arcs;
  final double wing;

  _BirdPainter({
    required this.scale,
    required this.breathe,
    required this.blink,
    required this.hop,
    required this.tilt,
    required this.beakOpen,
    required this.arcs,
    required this.wing,
  });

  static const Color _bodyColor = AppColors.secondary; // coral
  static const Color _wingColor = AppColors.primary; // purple
  static const Color _beakColor = Color(0xFFF7B928);
  static const Color _eyeColor = Color(0xFF232738);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(scale);
    // Bird origin: leaves room on the left for the sound arcs and on top for
    // the hop. `hop` lifts the whole bird (feet included).
    canvas.translate(14, 8 - hop);

    final body = Paint()
      ..color = _bodyColor
      ..isAntiAlias = true;
    final wingPaint = Paint()
      ..color = _wingColor
      ..isAntiAlias = true;
    final beakPaint = Paint()
      ..color = _beakColor
      ..isAntiAlias = true;
    final eyePaint = Paint()
      ..color = _eyeColor
      ..isAntiAlias = true;
    final legPaint = Paint()
      ..color = _beakColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    // --- Legs (stay put while the body breathes / tilts) ----------------------
    for (final x in const [17.0, 23.0]) {
      canvas.drawLine(Offset(x, 28), Offset(x, 35), legPaint);
      canvas.drawLine(Offset(x, 35), Offset(x - 2.5, 35), legPaint); // toes
    }

    // --- Body group: breathes, tilts back around the hips ---------------------
    canvas.save();
    canvas.translate(0, breathe);
    canvas.translate(20, 28);
    canvas.rotate(tilt);
    canvas.translate(-20, -28);

    // Tail
    final tail = Path()
      ..moveTo(27, 19)
      ..quadraticBezierTo(36, 17, 39, 24)
      ..quadraticBezierTo(34, 26, 28, 26)
      ..close();
    canvas.drawPath(tail, wingPaint);

    // Body + head
    canvas.drawOval(const Rect.fromLTRB(9, 12.5, 31, 29.5), body);
    canvas.drawCircle(const Offset(14, 14), 7, body);

    // Wing (hinged at its front end so it can flutter)
    canvas.save();
    canvas.translate(19, 21.5);
    canvas.rotate(-0.25 + wing);
    canvas.drawOval(const Rect.fromLTRB(-3, -3.5, 9, 3.5), wingPaint);
    canvas.restore();

    // Beak: two halves hinged at the mouth corner.
    const hinge = Offset(7.8, 15.0);

    canvas.save();
    canvas.translate(hinge.dx, hinge.dy);
    canvas.rotate(beakOpen * 0.4); // upper half swings up
    canvas.translate(-hinge.dx, -hinge.dy);
    canvas.drawPath(
      Path()
        ..moveTo(7.8, 13.2)
        ..lineTo(2.6, 14.6)
        ..lineTo(7.8, 15.0)
        ..close(),
      beakPaint,
    );
    canvas.restore();

    canvas.save();
    canvas.translate(hinge.dx, hinge.dy);
    canvas.rotate(-beakOpen * 0.3); // lower half swings down
    canvas.translate(-hinge.dx, -hinge.dy);
    canvas.drawPath(
      Path()
        ..moveTo(7.8, 15.0)
        ..lineTo(3.4, 15.6)
        ..lineTo(7.8, 16.8)
        ..close(),
      beakPaint,
    );
    canvas.restore();

    // Eye (squashes flat when blinking)
    canvas.save();
    canvas.translate(13, 12.4);
    canvas.scale(1, 1 - blink * 0.9);
    canvas.drawCircle(Offset.zero, 1.5, eyePaint);
    canvas.drawCircle(
      const Offset(0.6, -0.6),
      0.5,
      Paint()..color = Colors.white,
    );
    canvas.restore();

    // Sound arcs coming out of the beak.
    if (arcs > 0 && arcs < 1) {
      const tip = Offset(2.6, 14.6);
      for (var k = 0; k < 3; k++) {
        final local = ((arcs - k * 0.16) / 0.6).clamp(0.0, 1.0).toDouble();
        if (local <= 0 || local >= 1) continue;

        final arcPaint = Paint()
          ..color = _bodyColor.withValues(alpha: (1 - local) * 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true;
        canvas.drawArc(
          Rect.fromCircle(center: tip, radius: 3.0 + local * 8.0),
          math.pi - 0.8, // pointing left
          1.6,
          false,
          arcPaint,
        );
      }
    }

    canvas.restore(); // end body group
  }

  @override
  bool shouldRepaint(_BirdPainter old) =>
      old.scale != scale ||
      old.breathe != breathe ||
      old.blink != blink ||
      old.hop != hop ||
      old.tilt != tilt ||
      old.beakOpen != beakOpen ||
      old.arcs != arcs ||
      old.wing != wing;
}