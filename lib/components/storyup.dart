import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class Storyup extends StatefulWidget {
  final List<Map<String, dynamic>> stories;
  final int initialIndex;
  final int initialItemIndex;

  const Storyup({
    super.key,
    required this.stories,
    required this.initialIndex,
    this.initialItemIndex = 0,
  });

  @override
  State<Storyup> createState() => _StoryupState();
}

class _StoryupState extends State<Storyup>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<Map<String, dynamic>> items;

  VideoPlayerController? _videoController;

  int currentStoryIndex = 0;
  int currentIndex = 0;

  static const Duration storyDuration = Duration(seconds: 5);

  bool _isVideoLoading = false;
  bool _isVideoError = false;
  bool _isPaused = false;

  @override
  void initState() {
    super.initState();

    currentStoryIndex = widget.initialIndex;

    _loadCurrentStory();

    currentIndex = widget.initialItemIndex.clamp(
      0,
      items.isEmpty ? 0 : items.length - 1,
    );

    _controller = AnimationController(
      vsync: this,
      duration: storyDuration,
    );

    _controller.addStatusListener(_onAnimationStatus);

    _startStory();
  }

  void _loadCurrentStory() {
    items = List<Map<String, dynamic>>.from(
      widget.stories[currentStoryIndex]['items'] as List,
    );

    currentIndex = 0;
  }

  Future<void> _disposeVideo() async {
    final controller = _videoController;
    _videoController = null;

    if (controller != null) {
      await controller.pause();
      await controller.dispose();
    }
  }

  Future<void> _startStory() async {
    if (!mounted) return;

    await _disposeVideo();

    if (!mounted) return;

    if (items.isEmpty) {
      _nextUser();
      return;
    }

    final story = items[currentIndex];

    widget.stories[currentStoryIndex]['isViewed'] = true;

    _controller
      ..stop()
      ..reset()
      ..duration = storyDuration;

    _isPaused = false;
    _isVideoLoading = false;
    _isVideoError = false;

    if (mounted) {
      setState(() {});
    }

    if (story['type'] == 'video') {
      await _initializeVideo(story);
    } else {
      _controller.forward();
    }
  }

  Future<void> _initializeVideo(Map<String, dynamic> story) async {
    final videoUrl = story['videoUrl']?.toString();

    if (videoUrl == null || videoUrl.isEmpty) {
      if (!mounted) return;

      setState(() {
        _isVideoError = true;
      });

      _controller.forward();
      return;
    }

    setState(() {
      _isVideoLoading = true;
    });

    try {
      final videoController = VideoPlayerController.networkUrl(
        Uri.parse(videoUrl),
      );

      _videoController = videoController;

      await videoController.initialize();

      if (!mounted || _videoController != videoController) {
        await videoController.dispose();
        return;
      }

      videoController.setLooping(false);

      final duration = videoController.value.duration;

      _controller.duration = duration > Duration.zero
          ? duration
          : storyDuration;

      videoController.addListener(_onVideoChanged);

      setState(() {
        _isVideoLoading = false;
      });

      await videoController.play();
      _controller.forward();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isVideoLoading = false;
        _isVideoError = true;
      });

      _controller.forward();
    }
  }

  void _onVideoChanged() {
    final controller = _videoController;

    if (!mounted || controller == null) return;

    if (controller.value.hasError) {
      if (!_isVideoError) {
        setState(() {
          _isVideoError = true;
        });
      }
    }
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      _nextStory();
    }
  }

  Future<void> _nextStory() async {
    if (currentIndex < items.length - 1) {
      setState(() {
        currentIndex++;
      });

      await _startStory();
    } else {
      await _nextUser();
    }
  }

  Future<void> _nextUser() async {
    if (currentStoryIndex < widget.stories.length - 1) {
      setState(() {
        currentStoryIndex++;
        _loadCurrentStory();
      });

      await _startStory();
    } else {
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  Future<void> _previousStory() async {
    if (currentIndex > 0) {
      setState(() {
        currentIndex--;
      });

      await _startStory();
    } else {
      await _previousUser();
    }
  }

  Future<void> _previousUser() async {
    if (currentStoryIndex > 0) {
      setState(() {
        currentStoryIndex--;
        _loadCurrentStory();
        currentIndex = items.length - 1;
      });

      await _startStory();
    } else {
      final controller = _videoController;

      if (controller != null && controller.value.isInitialized) {
        await controller.seekTo(Duration.zero);
        await controller.play();
      }

      _controller
        ..stop()
        ..reset()
        ..forward();

      _isPaused = false;

      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _togglePause() async {
    if (_isVideoLoading) return;

    if (_isPaused) {
      await _videoController?.play();
      _controller.forward();
    } else {
      await _videoController?.pause();
      _controller.stop();
    }

    if (mounted) {
      setState(() {
        _isPaused = !_isPaused;
      });
    }
  }

  Widget _buildProgressBar(int index) {
    return Expanded(
      child: Container(
        height: 4,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: Colors.white38,
          borderRadius: BorderRadius.circular(10),
        ),
        clipBehavior: Clip.antiAlias,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            double progress;

            if (index < currentIndex) {
              progress = 1.0;
            } else if (index == currentIndex) {
              progress = _controller.value;
            } else {
              progress = 0.0;
            }

            return Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress,
                heightFactor: 1,
                child: Container(color: Colors.white),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildStoryContent(Map<String, dynamic> story) {
    final type = story['type']?.toString() ?? '';

    if (type == 'video') {
      if (_isVideoError) {
        return const Center(
          child: Text(
            'Video tidak dapat diputar',
            style: TextStyle(color: Colors.white),
          ),
        );
      }

      if (_isVideoLoading ||
          _videoController == null ||
          !_videoController!.value.isInitialized) {
        return const Center(
          child: CircularProgressIndicator(
            color: Colors.white,
          ),
        );
      }

      final controller = _videoController!;
      final videoSize = controller.value.size;

      return GestureDetector(
        onTap: _togglePause,
        child: SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: videoSize.width,
              height: videoSize.height,
              child: VideoPlayer(controller),
            ),
          ),
        ),
      );
    }

    if (type == 'image') {
      final imageUrl = story['imageUrl']?.toString();
      final imagePath = story['imagePath']?.toString();

      if (imageUrl != null && imageUrl.isNotEmpty) {
        return SizedBox.expand(
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Center(
                child: Text(
                  'Gagal menampilkan foto',
                  style: TextStyle(color: Colors.white),
                ),
              );
            },
          ),
        );
      }

      if (imagePath != null && imagePath.isNotEmpty) {
        return SizedBox.expand(
          child: Image.file(
            File(imagePath),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Center(
                child: Text(
                  'Gagal menampilkan foto',
                  style: TextStyle(color: Colors.white),
                ),
              );
            },
          ),
        );
      }

      return const Center(
        child: Text(
          'Foto tidak ditemukan',
          style: TextStyle(color: Colors.white),
        ),
      );
    }

    final backgroundColor =
        story['color'] as Color? ?? Colors.blueGrey;

    final storyText = story['text'] as String? ?? '';

    return Container(
      color: backgroundColor,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Text(
        storyText,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 28,
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onAnimationStatus);
    _controller.dispose();
    _videoController?.removeListener(_onVideoChanged);
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(
            color: Colors.white,
          ),
        ),
      );
    }

    final currentUser = widget.stories[currentStoryIndex];

    final username = currentUser['name']?.toString() ?? 'User';
    final initial = currentUser['initial']?.toString() ?? 'U';
    final avatarUrl = currentUser['avatarUrl']?.toString();

    final currentStory = items[currentIndex];

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) {
          final width = MediaQuery.of(context).size.width;

          if (details.localPosition.dx > width / 2) {
            _nextStory();
          } else {
            _previousStory();
          }
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: _buildStoryContent(currentStory),
            ),
            if (_isPaused && currentStory['type'] == 'video')
              const Center(
                child: Icon(
                  Icons.play_arrow,
                  color: Colors.white70,
                  size: 70,
                ),
              ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                child: Column(
                  children: [
                    Row(
                      children: List.generate(
                        items.length,
                        (index) => _buildProgressBar(index),
                      ),
                    ),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 19,
                          backgroundColor: Colors.white,
                          backgroundImage:
                              avatarUrl != null && avatarUrl.isNotEmpty
                                  ? NetworkImage(avatarUrl)
                                  : null,
                          child: avatarUrl == null || avatarUrl.isEmpty
                              ? Text(
                                  initial,
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          username,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: const Icon(
                            Icons.close,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
