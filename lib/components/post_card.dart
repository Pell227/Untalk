import 'dart:convert';
import 'dart:typed_data';

import 'package:facebook/models/notification_model.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../models/post_model.dart';
import '../utils/theme_controller.dart';
import '../widgets/posts/comment_section.dart';
import '../widgets/posts/reaction_button.dart';
import 'post_header.dart';
import '../services/notification_service.dart';
import '../models/notification_model.dart';

class PostCard extends StatefulWidget {
  final PostModel post;
  final String currentUserName;
  final bool isOwner;
  final VoidCallback onLike;
  final VoidCallback onSave;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const PostCard({
    super.key,
    required this.post,
    required this.currentUserName,
    required this.isOwner,
    required this.onLike,
    required this.onSave,
    required this.onEdit,
    required this.onDelete,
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

  List<Map<String, String>> get _mediaItems {
    if (post.media.isNotEmpty) {
      return post.media;
    }

    if (post.imageUrls.isNotEmpty) {
      return post.imageUrls
          .map((url) => {'url': url, 'type': 'image'})
          .toList();
    }

    return [];
  }

  int get _mediaCount {
    if (_mediaItems.isNotEmpty) {
      return _mediaItems.length;
    }

    return post.imagesBase64.length;
  }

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
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.25,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 0.8,
        ).chain(CurveTween(curve: Curves.easeIn)),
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

  void _openComments() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CommentSection(
          currentUserName: widget.currentUserName,
          postId: post.id,
        ),
      ),
    );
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

  Widget _buildNetworkImage(String imageUrl, bool isDark) {
    return SizedBox(
      width: double.infinity,
      height: 300,
      child: Image.network(
        imageUrl,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;

          return Container(
            height: 300,
            color: isDark
                ? const Color(0xFF3A3B3C)
                : Colors.grey.shade100,
            alignment: Alignment.center,
            child: const CircularProgressIndicator(
              color: Color(0xFF1877F2),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: 300,
            color: isDark
                ? const Color(0xFF3A3B3C)
                : Colors.grey.shade200,
            alignment: Alignment.center,
            child: const Icon(
              Icons.broken_image_outlined,
              size: 42,
              color: Colors.grey,
            ),
          );
        },
      ),
    );
  }

  Widget _buildBase64Image(String imageBase64, bool isDark) {
    final imageBytes = _getImageBytes(imageBase64);

    if (imageBytes == null) {
      return Container(
        width: double.infinity,
        height: 300,
        color: isDark
            ? const Color(0xFF3A3B3C)
            : Colors.grey.shade200,
        alignment: Alignment.center,
        child: const Icon(
          Icons.broken_image_outlined,
          size: 42,
          color: Colors.grey,
        ),
      );
    }

    return SizedBox(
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
    );
  }

  Widget _buildMediaItem(int index, bool isDark) {
    final mediaItems = _mediaItems;

    if (mediaItems.isEmpty) {
      return GestureDetector(
        onDoubleTap: _handleDoubleTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            _buildBase64Image(post.imagesBase64[index], isDark),
            _buildHeartAnimation(),
          ],
        ),
      );
    }

    final media = mediaItems[index];
    final url = media['url'] ?? '';
    final type = media['type'] ?? 'image';

    return GestureDetector(
      onDoubleTap: _handleDoubleTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (type == 'video')
            _PostVideoPlayer(
              key: ValueKey(url),
              url: url,
              isActive: index == _currentImageIndex,
            )
          else
            _buildNetworkImage(url, isDark),
          _buildHeartAnimation(),
        ],
      ),
    );
  }

  Widget _buildPostImages(bool isDark) {
    if (_mediaCount == 0) {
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
                itemCount: _mediaCount,
                onPageChanged: (index) {
                  setState(() {
                    _currentImageIndex = index;
                  });
                },
                itemBuilder: (context, index) {
                  return _buildMediaItem(index, isDark);
                },
              ),
            ),
            if (_mediaCount > 1)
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
                    '${_currentImageIndex + 1}/$_mediaCount',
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
        if (_mediaCount > 1)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _mediaCount,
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
    final initial =
        post.userName.isEmpty ? 'U' : post.userName[0].toUpperCase();

    final hasMedia = _mediaCount > 0;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, child) {
        final isDark = mode == ThemeMode.dark;

        final cardColor = isDark
            ? const Color(0xFF242526)
            : Colors.white;

        final textColor = isDark
            ? Colors.white
            : Colors.black87;

        return Container(
          color: cardColor,
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PostHeader(
                username: post.userName,
                timeAgo: _timeAgo,
                initial: initial,
                profileImage: post.avatarUrl,
                isOwner: widget.isOwner,
                onEdit: widget.onEdit,
                onDelete: widget.onDelete,
              ),
              if (hasMedia) _buildPostImages(isDark),
              if (post.content.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                  child: Text(
                    post.content,
                    style: TextStyle(
                      fontSize: 15,
                      color: textColor,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ReactionButton(
                  isLiked: post.isLiked,
                  isSaved: post.isSaved,
                  likeCount: post.likeCount,
                  onLike: widget.onLike,
                  onSave: widget.onSave,
                  onComment: _openComments,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PostVideoPlayer extends StatefulWidget {
  final String url;
  final bool isActive;

  const _PostVideoPlayer({
    super.key,
    required this.url,
    required this.isActive,
  });

  @override
  State<_PostVideoPlayer> createState() => _PostVideoPlayerState();
}

class _PostVideoPlayerState extends State<_PostVideoPlayer> {
  VideoPlayerController? _controller;
  bool _hasError = false;
  bool _isInitializing = false;

  @override
  void initState() {
    super.initState();

    if (widget.isActive) {
      _initializeVideo();
    }
  }

  @override
  void didUpdateWidget(covariant _PostVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.url != widget.url) {
      _resetController();

      if (widget.isActive) {
        _initializeVideo();
      }

      return;
    }

    if (oldWidget.isActive != widget.isActive) {
      if (widget.isActive) {
        if (_controller == null && !_isInitializing) {
          _initializeVideo();
        }
      } else {
        _controller?.pause();
      }
    }
  }

  Future<void> _resetController() async {
    final oldController = _controller;
    _controller = null;
    _hasError = false;
    _isInitializing = false;

    if (oldController != null) {
      await oldController.dispose();
    }
  }

  Future<void> _initializeVideo() async {
    if (_isInitializing || !widget.isActive) return;

    _isInitializing = true;

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.url),
    );

    _controller = controller;

    try {
      await controller.initialize();

      if (!mounted || _controller != controller) {
        await controller.dispose();
        return;
      }

      await controller.setLooping(true);

      if (!mounted || _controller != controller) return;

      setState(() {
        _hasError = false;
        _isInitializing = false;
      });
    } catch (_) {
      if (!mounted || _controller != controller) {
        await controller.dispose();
        return;
      }

      setState(() {
        _hasError = true;
        _isInitializing = false;
      });
    }
  }

  Future<void> _togglePlayback() async {
    final controller = _controller;

    if (controller == null ||
        !controller.value.isInitialized ||
        !widget.isActive) {
      return;
    }

    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      await controller.play();
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    if (_hasError) {
      return Container(
        width: double.infinity,
        height: 300,
        color: Colors.black,
        alignment: Alignment.center,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              color: Colors.white,
              size: 40,
            ),
            SizedBox(height: 8),
            Text(
              'Video tidak dapat diputar',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
      );
    }

    if (controller == null || !controller.value.isInitialized) {
      return Container(
        width: double.infinity,
        height: 300,
        color: Colors.black,
        alignment: Alignment.center,
        child: widget.isActive
            ? const CircularProgressIndicator(
                color: Colors.white,
              )
            : const Icon(
                Icons.play_circle_outline,
                color: Colors.white70,
                size: 48,
              ),
      );
    }

    return GestureDetector(
      onTap: _togglePlayback,
      child: Container(
        width: double.infinity,
        height: 300,
        color: Colors.black,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: VideoPlayer(controller),
              ),
            ),
            if (!controller.value.isPlaying)
              Container(
                decoration: const BoxDecoration(
                  color: Colors.black45,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(12),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 42,
                ),
              ),
          ],
        ),
      ),
    );
  }
}