
import 'package:flutter/material.dart';
import '../../utils/theme_controller.dart';

class CreatePostBox extends StatelessWidget {
  final String userName;
  final String? avatarUrl;
  final VoidCallback onTap;

  const CreatePostBox({
    super.key,
    required this.userName,
    this.avatarUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, child) {
        final isDark = mode == ThemeMode.dark;

        final cardColor = isDark
            ? const Color(0xFF242526)
            : Colors.white;

        final inputColor = isDark
            ? const Color(0xFF3A3B3C)
            : const Color(0xFFF0F2F5);

        final textColor = isDark
            ? Colors.white
            : Colors.grey.shade700;

        return Card(
          margin: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          color: cardColor,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: const Color(0xFF1877F2),
                  backgroundImage:
                      avatarUrl != null && avatarUrl!.isNotEmpty
                          ? NetworkImage(avatarUrl!)
                          : null,
                  child: avatarUrl == null || avatarUrl!.isEmpty
                      ? Text(
                          userName.isEmpty
                              ? 'U'
                              : userName[0].toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: onTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: inputColor,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Text(
                        "What's on your mind, $userName?",
                        style: TextStyle(
                          color: textColor,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: onTap,
                  tooltip: 'Buat postingan',
                  icon: Icon(
                    Icons.photo_library_outlined,
                    color: Colors.green.shade600,
                    size: 27,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
