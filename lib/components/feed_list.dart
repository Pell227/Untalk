import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/post_model.dart';
import '../utils/theme_controller.dart';
import 'post_card.dart';

class FeedList extends StatelessWidget {
  final List<PostModel> posts;
  final ValueChanged<PostModel> onLike;
  final ValueChanged<PostModel> onSave;
  final ValueChanged<PostModel> onEdit;
  final ValueChanged<PostModel> onDelete;
  final String currentUserName;

  const FeedList({
    super.key,
    required this.posts,
    required this.onLike,
    required this.onSave,
    required this.onEdit,
    required this.onDelete,
    required this.currentUserName,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, child) {
        final isDark = mode == ThemeMode.dark;
        final currentUserId = FirebaseAuth.instance.currentUser?.uid;

        if (posts.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Text(
                'Belum ada postingan. Jadilah yang pertama!',
                style: TextStyle(
                  color: isDark ? Colors.white70 : Colors.black87,
                ),
              ),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          primary: false,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: posts.length,
          itemBuilder: (context, index) {
            final post = posts[index];
            final isOwner = post.userId == currentUserId;

            return PostCard(
              post: post,
              currentUserName: currentUserName,
              isOwner: isOwner,
              onLike: () => onLike(post),
              onSave: () => onSave(post),
              onEdit: () => onEdit(post),
              onDelete: () => onDelete(post),
            );
          },
        );
      },
    );
  }
}
