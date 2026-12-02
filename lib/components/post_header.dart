import 'package:flutter/material.dart';
import '../utils/theme_controller.dart';

class PostHeader extends StatelessWidget {
  final String username;
  final String timeAgo;
  final String initial;
  final String? profileImage;
  final bool isOwner;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onReport;

  const PostHeader({
    super.key,
    required this.username,
    required this.timeAgo,
    required this.initial,
    this.profileImage,
    this.isOwner = false,
    this.onEdit,
    this.onDelete,
    this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    final hasProfileImage =
        profileImage != null && profileImage!.trim().isNotEmpty;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, child) {
        final isDark = mode == ThemeMode.dark;

        final textColor = isDark ? Colors.white : Colors.black;
        final secondaryTextColor =
            isDark ? Colors.white60 : Colors.grey.shade600;
        final avatarBackground = isDark
            ? const Color(0xFF3A3B3C)
            : Colors.blueGrey.shade100;
        final menuBackground =
            isDark ? const Color(0xFF242526) : Colors.white;

        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: avatarBackground,
                backgroundImage: hasProfileImage
                    ? NetworkImage(profileImage!)
                    : null,
                onBackgroundImageError:
                    hasProfileImage ? (_, __) {} : null,
                child: !hasProfileImage
                    ? Text(
                        initial,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: textColor,
                          fontSize: 17,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      timeAgo,
                      style: TextStyle(
                        fontSize: 11,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                color: menuBackground,
                icon: Icon(
                  Icons.more_horiz,
                  color: textColor,
                ),
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      onEdit?.call();
                      break;
                    case 'delete':
                      onDelete?.call();
                      break;
                    case 'report':
                      onReport?.call();
                      break;
                  }
                },
                itemBuilder: (context) {
                  if (isOwner) {
                    return [
                      PopupMenuItem<String>(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: 20,
                              color: textColor,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Edit Post',
                              style: TextStyle(color: textColor),
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuItem<String>(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                              size: 20,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Delete Post',
                              style: TextStyle(color: Colors.red),
                            ),
                          ],
                        ),
                      ),
                    ];
                  }

                  return [
                    PopupMenuItem<String>(
                      value: 'report',
                      child: Row(
                        children: [
                          Icon(
                            Icons.flag_outlined,
                            size: 20,
                            color: textColor,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Report Post',
                            style: TextStyle(color: textColor),
                          ),
                        ],
                      ),
                    ),
                  ];
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
