import 'package:flutter/material.dart';

class ReactionButton extends StatelessWidget {
  final bool isLiked;
  final bool isSaved;
  final VoidCallback onLike;
  final VoidCallback onSave;

  const ReactionButton({
    super.key,
    required this.isLiked,
    required this.isSaved,
    required this.onLike,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildButton(
            icon: isLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
            label: 'Like',
            color: isLiked ? const Color(0xFF1877F2) : const Color(0xFF65676B),
            onTap: onLike,
          ),
        ),

        Expanded(
          child: _buildButton(
            icon: isSaved ? Icons.bookmark : Icons.bookmark_border,
            label: isSaved ? 'Saved' : 'Save',
            color: isSaved ? const Color(0xFF1877F2) : const Color(0xFF65676B),
            onTap: onSave,
          ),
        ),
      ],
    );
  }

  Widget _buildButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),

            const SizedBox(width: 6),

            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
