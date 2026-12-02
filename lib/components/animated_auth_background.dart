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
  bool _didPrecache = false;

  final List<String> _activityImages = const [
    'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?w=720&q=75',
    'https://images.unsplash.com/photo-1511632765486-a01980e01a18?w=720&q=75',
    'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?w=720&q=75',
    'https://images.unsplash.com/photo-1543269865-cbf427effbad?w=720&q=75',
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    _zoomController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat(reverse: true);

    _slideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_pageController.hasClients) {
        _currentPage++;
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didPrecache) {
      _didPrecache = true;
      for (final url in _activityImages) {
        precacheImage(NetworkImage(url), context);
      }
    }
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
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _zoomController,
            builder: (context, child) {
              final double scale = 1.0 + (_zoomController.value * 0.05);
              return Transform.scale(
                scale: scale,
                filterQuality: FilterQuality.medium,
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
                  cacheWidth: 720,
                  filterQuality: FilterQuality.medium,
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

          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x6BFFFFFF),
                  Color(0x38FFFFFF),
                  Color(0x26000000),
                ],
              ),
            ),
          ),

          DecoratedBox(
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
      ),
    );
  }
}