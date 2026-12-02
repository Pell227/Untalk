import 'package:flutter/material.dart';

class NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;
  final bool scanMotion;
  final Widget Function(Color color, bool isActive)? iconBuilder;

  const NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
    this.scanMotion = false,
    this.iconBuilder,
  });
}

class AppBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<NavItem> items;

  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final activeColor = theme.colorScheme.primary;
    final inactiveColor = isDark ? Colors.white60 : Colors.black54;
    final background = isDark ? const Color(0xFF242526) : Colors.white;
    final borderColor = isDark ? Colors.white12 : Colors.black12;

    return Container(
      decoration: BoxDecoration(
        color: background,
        border: Border(top: BorderSide(color: borderColor, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: Row(
            children: List.generate(items.length, (i) {
              final bool isFriendTabOffline = (i == 1 && currentIndex == 0);

              return Expanded(
                child: _NavBarButton(
                  item: items[i],
                  isActive: i == currentIndex,
                  overrideIcon:
                      isFriendTabOffline ? Icons.person_outline_rounded : null,
                  activeColor: activeColor,
                  inactiveColor: inactiveColor,
                  onTap: () => onTap(i),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavBarButton extends StatelessWidget {
  final NavItem item;
  final bool isActive;
  final IconData? overrideIcon;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _NavBarButton({
    required this.item,
    required this.isActive,
    this.overrideIcon,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? activeColor : inactiveColor;
    final displayIcon =
        overrideIcon ?? (isActive ? item.activeIcon : item.icon);

    // Custom icon (e.g. the clapperboard) or a normal Material icon.
    final Widget icon = item.iconBuilder != null
        ? item.iconBuilder!(color, isActive)
        : SearchScanMotion(
            enabled: item.scanMotion,
            play: isActive,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Icon(
                displayIcon,
                key: ValueKey(displayIcon),
                size: 27,
                color: color,
              ),
            ),
          );

    return Semantics(
      button: true,
      selected: isActive,
      label: item.badgeCount > 0
          ? '${item.label}, ${item.badgeCount} new'
          : item.label,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        child: Stack(
          fit: StackFit.expand, // fill the full bar height
          children: [
            // Active indicator line, right under the divider
            Align(
              alignment: Alignment.topCenter,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                height: 3,
                width: isActive ? 36 : 0,
                decoration: BoxDecoration(
                  color: activeColor,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(3),
                  ),
                ),
              ),
            ),
            // Icon + badge, centered in the bar
            Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  icon,
                  if (item.badgeCount > 0)
                    Positioned(
                      top: -5,
                      right: -10,
                      child: _Badge(count: item.badgeCount),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final int count;
  const _Badge({required this.count});

  @override
  Widget build(BuildContext context) {
    final text = count > 99 ? '99+' : '$count';

    return Container(
      constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE41E3F),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Theme.of(context).scaffoldBackgroundColor,
          width: 1.5,
        ),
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

/// Magnifying glass motion: original place -> point A (pause) ->
/// point B (pause) -> back to the original place.
class SearchScanMotion extends StatefulWidget {
  final bool enabled;
  final bool play;
  final Widget child;

  const SearchScanMotion({
    super.key,
    required this.child,
    required this.play,
    this.enabled = true,
  });

  @override
  State<SearchScanMotion> createState() => _SearchScanMotionState();
}

class _SearchScanMotionState extends State<SearchScanMotion>
    with SingleTickerProviderStateMixin {
  static const Offset _pointA = Offset(-6, -5);
  static const Offset _pointB = Offset(6, 4);

  late final AnimationController _controller;
  late final Animation<Offset> _offset;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _offset = TweenSequence<Offset>([
      TweenSequenceItem(
        tween: Tween(begin: Offset.zero, end: _pointA)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 18,
      ),
      TweenSequenceItem(tween: ConstantTween(_pointA), weight: 14),
      TweenSequenceItem(
        tween: Tween(begin: _pointA, end: _pointB)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 24,
      ),
      TweenSequenceItem(tween: ConstantTween(_pointB), weight: 14),
      TweenSequenceItem(
        tween: Tween(begin: _pointB, end: Offset.zero)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 30,
      ),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(SearchScanMotion oldWidget) {
    super.didUpdateWidget(oldWidget);

    final becameActive = !oldWidget.play && widget.play;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    if (widget.enabled && becameActive && !reduceMotion) {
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
    if (!widget.enabled) return widget.child;

    return AnimatedBuilder(
      animation: _offset,
      child: widget.child,
      builder: (context, child) {
        return Transform.translate(offset: _offset.value, child: child);
      },
    );
  }
}