
import 'package:flutter/material.dart';

import '../models/post_model.dart';
import 'post_card.dart';

class FeedList extends StatelessWidget {
  final List<PostModel> posts;
  final ValueChanged<PostModel> onLike;
  final ValueChanged<PostModel> onSave;
  final String currentUserName;

  const FeedList({
    super.key,
    required this.posts,
    required this.onLike,
    required this.onSave,
    required this.currentUserName,
  });

  @override
  Widget build(BuildContext context) {
    if (posts.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada postingan. Jadilah yang pertama!',
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];

        return PostCard(
          post: post,
          currentUserName: currentUserName,
          onLike: () => onLike(post),
          onSave: () => onSave(post),
        );
      },
    );
  }
}
