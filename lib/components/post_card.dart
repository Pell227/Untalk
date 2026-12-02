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

  final PageController _pageController = PageController();

  int _currentImageIndex = 0;

  PostModel get post => widget.post;

  bool get _hasSupabaseImages => post.imageUrls.isNotEmpty;

  int get _imageCount => _hasSupabaseImages
      ? post.imageUrls.length
      : post.imagesBase64.length;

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
    _pageController.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    _heartController.forward(from: 0);

    if (!post.isLiked) {
      widget.onLike();
    }
  }

  Uint8List? _getImageBytes(String imageBase64) {
    try {
      return base64Decode(imageBase64);
    } catch (_) {
      return null;
    }
  }

  Widget _buildHeartAnimation() {
    return IgnorePointer(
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
    );
  }

  Widget _buildNetworkImage(String imageUrl) {
    return GestureDetector(
      onDoubleTap: _handleDoubleTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: double.infinity,
            height: 300,
            child: Image.network(
              imageUrl,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) {
                  return child;
                }

                return Container(
                  height: 300,
                  color: Colors.grey.shade100,
                  alignment: Alignment.center,
                  child: const CircularProgressIndicator(
                    color: Color(0xFF1877F2),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 300,
                  color: Colors.grey.shade200,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    size: 42,
                    color: Colors.grey,
                  ),
                );
              },
            ),
          ),
          _buildHeartAnimation(),
        ],
      ),
    );
  }

  Widget _buildBase64Image(String imageBase64) {
    final imageBytes = _getImageBytes(imageBase64);

    if (imageBytes == null) {
      return Container(
        width: double.infinity,
        height: 300,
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
            height: 300,
            child: Image.memory(
              imageBytes,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    size: 42,
                  ),
                );
              },
            ),
          ),
          _buildHeartAnimation(),
        ],
      ),
    );
  }

  Widget _buildPostImages() {
    if (_imageCount == 0) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        Stack(
          children: [
            SizedBox(
              height: 300,
              child: PageView.builder(
                controller: _pageController,
                itemCount: _imageCount,
                onPageChanged: (index) {
                  setState(() {
                    _currentImageIndex = index;
                  });
                },
                itemBuilder: (context, index) {
                  if (_hasSupabaseImages) {
                    return _buildNetworkImage(
                      post.imageUrls[index],
                    );
                  }

                  return _buildBase64Image(
                    post.imagesBase64[index],
                  );
                },
              ),
            ),

            if (_imageCount > 1)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_currentImageIndex + 1}/$_imageCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),

        if (_imageCount > 1)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _imageCount,
                (index) {
                  final isActive = index == _currentImageIndex;

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: isActive ? 8 : 6,
                    height: isActive ? 8 : 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isActive
                          ? const Color(0xFF1877F2)
                          : Colors.grey.shade400,
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final initial = post.userName.isEmpty
        ? 'U'
        : post.userName[0].toUpperCase();

    final hasImage = _imageCount > 0;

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

          if (hasImage) _buildPostImages(),

          if (post.content.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                14,
                10,
                14,
                8,
              ),
              child: Text(
                post.content,
                style: const TextStyle(fontSize: 15),
              ),
            ),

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
