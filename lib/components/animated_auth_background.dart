import 'dart:async';
import 'package:flutter/material.dart';

class AnimatedAuthBackground extends StatefulWidget {
  const AnimatedAuthBackground({super.key});

  @override
  State<AnimatedAuthBackground> createState() => _AnimatedAuthBackgroundState();
}

class _AnimatedAuthBackgroundState extends State<AnimatedAuthBackground>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _zoomController;
  Timer? _slideTimer;
  int _currentPage = 0;

  final List<String> _activityImages = const [
    'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?w=900&q=80',
    'https://images.unsplash.com/photo-1511632765486-a01980e01a18?w=900&q=80',
    'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?w=900&q=80',
    'https://images.unsplash.com/photo-1543269865-cbf427effbad?w=900&q=80',
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    _zoomController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);

    _slideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_pageController.hasClients) {
        _currentPage++;
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 950),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    _pageController.dispose();
    _zoomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedBuilder(
          animation: _zoomController,
          builder: (context, child) {
            final double scale = 1.0 + (_zoomController.value * 0.06);
            return Transform.scale(
              scale: scale,
              child: child,
            );
          },
          child: PageView.builder(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            itemBuilder: (context, index) {
              final imageUrl =
                  _activityImages[index % _activityImages.length];
              return Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFF3E5F8),
                        Color(0xFFFDE8E8),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: 0.42),
                Colors.white.withValues(alpha: 0.22),
                Colors.black.withValues(alpha: 0.15),
              ],
            ),
          ),
        ),

        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFFAB1FCA).withValues(alpha: 0.34),
                const Color(0xFFF87572).withValues(alpha: 0.34),
              ],
            ),
          ),
        ),
      ],
    );
  }
}