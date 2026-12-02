
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/post_model.dart';
import '../widgets/posts/comment_section.dart';
import '../widgets/posts/reaction_button.dart';
import 'post_header.dart';

class PostCard extends StatefulWidget {
  final PostModel post;
  final String currentUserName;
  final VoidCallback onLike;
  final VoidCallback onSave;

  const PostCard({
    super.key,
    required this.post,
    required this.currentUserName,
    required this.onLike,
    required this.onSave,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _heartController;
  late Animation<double> _heartScale;
  late Animation<double> _heartOpacity;

  PostModel get post => widget.post;

  String get _timeAgo {
    final difference = DateTime.now().difference(post.createdAt);

    if (difference.inMinutes < 1) {
      return 'Baru saja';
    }

    if (difference.inHours < 1) {
      return '${difference.inMinutes} menit yang lalu';
    }

    if (difference.inDays < 1) {
      return '${difference.inHours} jam yang lalu';
    }

    return '${difference.inDays} hari yang lalu';
  }

  @override
  void initState() {
    super.initState();

    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _heartScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.4,
          end: 1.25,
        ).chain(
          CurveTween(curve: Curves.easeOut),
        ),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.25,
          end: 1.0,
        ).chain(
          CurveTween(curve: Curves.easeInOut),
        ),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 0.8,
        ).chain(
          CurveTween(curve: Curves.easeIn),
        ),
        weight: 30,
      ),
    ]).animate(_heartController);

    _heartOpacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.0,
          end: 1.0,
        ),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 0.0,
        ),
        weight: 35,
      ),
    ]).animate(_heartController);
  }

  @override
  void dispose() {
    _heartController.dispose();
    super.dispose();
  }

  // Double-tap foto untuk memberikan Like
  void _handleDoubleTap() {
    _heartController.forward(from: 0);

    if (!post.isLiked) {
      widget.onLike();
    }
  }

  // Mengubah Base64 menjadi bytes untuk ditampilkan
  Uint8List? _getImageBytes() {
    final imageBase64 = post.imageBase64;

    if (imageBase64 == null || imageBase64.isEmpty) {
      return null;
    }

    try {
      return base64Decode(imageBase64);
    } catch (_) {
      return null;
    }
  }

  // Menampilkan foto postingan
  Widget _buildPostImage() {
    final imageBytes = _getImageBytes();

    if (imageBytes == null) {
      return Container(
        width: double.infinity,
        height: 220,
        color: Colors.grey.shade200,
        alignment: Alignment.center,
        child: const Icon(
          Icons.broken_image_outlined,
          size: 42,
          color: Colors.grey,
        ),
      );
    }

    return GestureDetector(
      onDoubleTap: _handleDoubleTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: double.infinity,
            child: Image.memory(
              imageBytes,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) {
                return const SizedBox(
                  height: 220,
                  child: Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 42,
                    ),
                  ),
                );
              },
            ),
          ),

          // Animasi hati ketika foto di-double-tap
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _heartController,
              builder: (context, child) {
                return Opacity(
                  opacity: _heartOpacity.value,
                  child: Transform.scale(
                    scale: _heartScale.value,
                    child: const Icon(
                      Icons.favorite,
                      color: Colors.white,
                      size: 105,
                      shadows: [
                        Shadow(
                          color: Colors.black38,
                          blurRadius: 12,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initial = post.userName.isEmpty
        ? 'U'
        : post.userName[0].toUpperCase();

    final hasImage =
        post.imageBase64 != null && post.imageBase64!.isNotEmpty;

    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PostHeader(
            username: post.userName,
            timeAgo: _timeAgo,
            initial: initial,
            profileImage: post.avatarUrl,
          ),

          // Foto postingan
          if (hasImage) _buildPostImage(),

          // Caption tanpa foto
          if (!hasImage && post.content.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              child: Text(
                post.content,
                style: const TextStyle(fontSize: 15),
              ),
            ),

          // Caption dengan foto
          if (hasImage && post.content.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                14,
                10,
                14,
                4,
              ),
              child: Text(
                post.content,
                style: const TextStyle(fontSize: 15),
              ),
            ),

          // Jumlah Like
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
            ),
            child: Text(
              '${post.likeCount} suka',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),

          const SizedBox(height: 4),

          // Tombol Like dan Save
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
            ),
            child: ReactionButton(
              isLiked: post.isLiked,
              isSaved: post.isSaved,
              onLike: widget.onLike,
              onSave: widget.onSave,
            ),
          ),

          const Divider(height: 1),

          // Bagian komentar
          Padding(
            padding: const EdgeInsets.fromLTRB(
              14,
              8,
              14,
              12,
            ),
            child: CommentSection(
              currentUserName: widget.currentUserName,
              postId: post.id,
            ),
          ),
        ],
      ),
    );
  }
}
