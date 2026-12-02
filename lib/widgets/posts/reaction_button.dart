import 'package:flutter/material.dart';
import '../../utils/theme_controller.dart';

class ReactionButton extends StatelessWidget {
  final bool isLiked;
  final bool isSaved;
  final int likeCount;
  final VoidCallback onLike;
  final VoidCallback onSave;
  final VoidCallback? onComment;

  const ReactionButton({
    super.key,
    required this.isLiked,
    required this.isSaved,
    required this.likeCount,
    required this.onLike,
    required this.onSave,
    this.onComment,
  });

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFFE53965);
    const saveColor = Color(0xFF1877F2);

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, child) {
        final isDark = mode == ThemeMode.dark;
        final inactiveColor =
            isDark ? Colors.white70 : const Color(0xFF65676B);

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildIconButton(
                    icon: isLiked
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: isLiked ? activeColor : inactiveColor,
                    onTap: onLike,
                  ),
                  Text(
                    '$likeCount',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: inactiveColor,
                    ),
                  ),
                ],
              ),
              _buildIconButton(
                icon: Icons.mode_comment_outlined,
                color: inactiveColor,
                onTap: onComment,
              ),
              const Spacer(),
              _buildIconButton(
                icon: isSaved
                    ? Icons.bookmark
                    : Icons.bookmark_border,
                color: isSaved ? saveColor : inactiveColor,
                onTap: onSave,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        child: Icon(
          icon,
          color: color,
          size: 23,
        ),
      ),
    );
  }
}
