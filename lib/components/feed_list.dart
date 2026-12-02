import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/post_model.dart';
import 'post_card.dart';

class FeedList extends StatelessWidget {
  final List<PostModel> posts;
  final Function(PostModel) onLike;
  final Function(PostModel) onSave;
  final Function(PostModel) onEdit;
  final Function(PostModel) onDelete;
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
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (posts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 50),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.article_outlined,
                size: 55,
                color: Colors.grey,
              ),
              SizedBox(height: 12),
              Text(
                'Belum ada postingan',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Jadilah yang pertama membagikan sesuatu!',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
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
          key: ValueKey(post.id),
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
  }
}
