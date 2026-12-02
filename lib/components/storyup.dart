import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
    with TickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final SupabaseClient _supabase = Supabase.instance.client;

  late AnimationController _progressController;
  VideoPlayerController? _videoController;

  late int _currentStoryIndex;
  late int _currentItemIndex;

  List<Map<String, dynamic>> _currentItems = [];
  List<dynamic> _reactions = [];

  bool _isLoading = true;
  bool _isDeleting = false;
  bool _isAdvancing = false;
  bool _isReacting = false;

  String get _currentUserId => _auth.currentUser?.uid ?? '';

  Map<String, dynamic> get _currentStory {
    if (_currentItems.isEmpty ||
        _currentItemIndex < 0 ||
        _currentItemIndex >= _currentItems.length) {
      return {};
    }

    return _currentItems[_currentItemIndex];
  }

  bool get _isMyStory {
    return _currentStory['userId']?.toString() == _currentUserId &&
        _currentUserId.isNotEmpty;
  }

  bool get _hasReacted {
    return _reactions.contains(_currentUserId);
  }

  @override
  void initState() {
    super.initState();

    _currentStoryIndex = widget.initialIndex;
    _currentItemIndex = widget.initialItemIndex;

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCurrentStory();
    });
  }

  @override
  void dispose() {
    _progressController.dispose();
    _videoController?.removeListener(_videoListener);
    _videoController?.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _getItems(
    Map<String, dynamic> storyGroup,
  ) {
    final rawItems = storyGroup['items'] ??
        storyGroup['stories'] ??
        storyGroup['media'];

    if (rawItems is List) {
      return rawItems
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    if (storyGroup.containsKey('id')) {
      return [Map<String, dynamic>.from(storyGroup)];
    }

    return [];
  }

  int _findNextNonEmptyGroup(int startIndex) {
    for (int i = startIndex; i < widget.stories.length; i++) {
      if (_getItems(widget.stories[i]).isNotEmpty) {
        return i;
      }
    }

    return -1;
  }

  int _findPreviousNonEmptyGroup(int startIndex) {
    for (int i = startIndex; i >= 0; i--) {
      if (_getItems(widget.stories[i]).isNotEmpty) {
        return i;
      }
    }

    return -1;
  }

  Future<void> _loadCurrentStory() async {
    if (!mounted) return;

    final validIndex = _findNextNonEmptyGroup(_currentStoryIndex);

    if (validIndex == -1) {
      Navigator.pop(context);
      return;
    }

    _currentStoryIndex = validIndex;
    _currentItems = _getItems(widget.stories[_currentStoryIndex]);

    if (_currentItemIndex < 0 ||
        _currentItemIndex >= _currentItems.length) {
      _currentItemIndex = 0;
    }

    await _startStory();
  }

  Future<void> _startStory() async {
    if (!mounted || _currentItems.isEmpty) return;

    _isAdvancing = false;

    _progressController.stop();
    _progressController.reset();

    final previousController = _videoController;
    _videoController = null;

    previousController?.removeListener(_videoListener);

    if (previousController != null) {
      await previousController.dispose();
    }

    if (!mounted) return;

    final story = _currentStory;

    _reactions = List<dynamic>.from(
      story['reactions'] ?? [],
    );

    setState(() {
      _isLoading = true;
      _isReacting = false;
    });

    await _markAsViewed(story);

    if (!mounted) return;

    final type = story['type']?.toString() ?? 'image';

    final videoUrl = story['videoUrl']?.toString() ??
        (type == 'video'
            ? story['mediaUrl']?.toString() ?? ''
            : '');

    if (type == 'video' && videoUrl.isNotEmpty) {
      await _initializeVideo(videoUrl);
    } else {
      _showImageStory();
    }
  }

  void _showImageStory() {
    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });

    _progressController.duration = const Duration(seconds: 5);

    _progressController.forward().then((_) {
      if (mounted && !_isAdvancing) {
        _nextItem();
      }
    });
  }

  Future<void> _markAsViewed(
    Map<String, dynamic> story,
  ) async {
    final storyId = story['id']?.toString();

    if (storyId == null ||
        storyId.isEmpty ||
        _currentUserId.isEmpty) {
      return;
    }

    try {
      await _firestore
          .collection('stories')
          .doc(storyId)
          .update({
        'viewedBy': FieldValue.arrayUnion([
          _currentUserId,
        ]),
      });

      final viewedBy = List<dynamic>.from(
        story['viewedBy'] ?? [],
      );

      if (!viewedBy.contains(_currentUserId)) {
        viewedBy.add(_currentUserId);
      }

      story['viewedBy'] = viewedBy;
    } catch (e) {
      debugPrint('Gagal menyimpan status viewed: $e');
    }
  }

  Future<void> _initializeVideo(String videoUrl) async {
    VideoPlayerController? controller;

    try {
      controller = VideoPlayerController.networkUrl(
        Uri.parse(videoUrl),
      );

      _videoController = controller;

      await controller.initialize();

      if (!mounted || _videoController != controller) {
        await controller.dispose();
        return;
      }

      final duration = controller.value.duration;

      if (duration.inMilliseconds <= 0) {
        _showImageStory();
        return;
      }

      controller.addListener(_videoListener);

      _progressController.duration = duration;

      setState(() {
        _isLoading = false;
      });

      await controller.play();

      if (!mounted || _videoController != controller) return;

      _progressController.forward();
    } catch (e) {
      debugPrint('Gagal memutar video story: $e');

      controller?.removeListener(_videoListener);

      if (_videoController == controller) {
        _videoController = null;
      }

      await controller?.dispose();

      if (!mounted) return;

      _showImageStory();
    }
  }

  void _videoListener() {
    final controller = _videoController;

    if (controller == null || !mounted || _isAdvancing) return;

    if (controller.value.hasError) {
      _nextItem();
      return;
    }

    if (controller.value.isInitialized &&
        controller.value.duration.inMilliseconds > 0 &&
        controller.value.position >= controller.value.duration) {
      _nextItem();
    }
  }

  void _nextItem() {
    if (!mounted ||
        _isAdvancing ||
        _isLoading ||
        _isDeleting) {
      return;
    }

    _isAdvancing = true;

    if (_currentItemIndex < _currentItems.length - 1) {
      setState(() {
        _currentItemIndex++;
      });

      _startStory();
    } else {
      _nextUser();
    }
  }

  void _previousItem() {
    if (!mounted ||
        _isAdvancing ||
        _isLoading ||
        _isDeleting) {
      return;
    }

    _isAdvancing = true;

    if (_currentItemIndex > 0) {
      setState(() {
        _currentItemIndex--;
      });

      _startStory();
      return;
    }

    final previousGroupIndex =
        _findPreviousNonEmptyGroup(_currentStoryIndex - 1);

    if (previousGroupIndex == -1) {
      _isAdvancing = false;
      _startStory();
      return;
    }

    setState(() {
      _currentStoryIndex = previousGroupIndex;
      _currentItems = _getItems(
        widget.stories[_currentStoryIndex],
      );
      _currentItemIndex = _currentItems.length - 1;
    });

    _startStory();
  }

  void _nextUser() {
    if (!mounted) return;

    final nextGroupIndex =
        _findNextNonEmptyGroup(_currentStoryIndex + 1);

    if (nextGroupIndex == -1) {
      Navigator.pop(context);
      return;
    }

    setState(() {
      _currentStoryIndex = nextGroupIndex;
      _currentItemIndex = 0;
      _currentItems = _getItems(
        widget.stories[_currentStoryIndex],
      );
    });

    _startStory();
  }

  void _handleTap(TapUpDetails details) {
    if (_isLoading ||
        _isDeleting ||
        _isAdvancing ||
        !mounted) {
      return;
    }

    final width = MediaQuery.of(context).size.width;
    final dx = details.globalPosition.dx;

    if (dx > width * 0.5) {
      _nextItem();
    } else {
      _previousItem();
    }
  }

  Future<void> _toggleReaction() async {
    if (_isMyStory ||
        _currentUserId.isEmpty ||
        _isReacting ||
        _isLoading ||
        _isDeleting) {
      return;
    }

    final storyId = _currentStory['id']?.toString();

    if (storyId == null || storyId.isEmpty) return;

    final alreadyReacted = _hasReacted;

    setState(() {
      _isReacting = true;

      if (alreadyReacted) {
        _reactions.remove(_currentUserId);
      } else {
        _reactions.add(_currentUserId);
      }
    });

    try {
      await _firestore
          .collection('stories')
          .doc(storyId)
          .update({
        'reactions': alreadyReacted
            ? FieldValue.arrayRemove([
                _currentUserId,
              ])
            : FieldValue.arrayUnion([
                _currentUserId,
              ]),
      });
    } catch (e) {
      debugPrint('Gagal mengirim reaksi: $e');

      if (!mounted) return;

      setState(() {
        if (alreadyReacted) {
          if (!_reactions.contains(_currentUserId)) {
            _reactions.add(_currentUserId);
          }
        } else {
          _reactions.remove(_currentUserId);
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mengirim reaksi'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isReacting = false;
        });
      }
    }
  }

  Future<void> _deleteCurrentStory() async {
    if (_isDeleting || _isLoading || _isAdvancing) return;

    final storyId = _currentStory['id']?.toString();

    if (storyId == null || storyId.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Story?'),
          content: const Text(
            'Story ini akan dihapus secara permanen.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Hapus',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      final storagePath =
          _currentStory['storagePath']?.toString();

      await _firestore
          .collection('stories')
          .doc(storyId)
          .delete();

      if (storagePath != null && storagePath.isNotEmpty) {
        try {
          await _supabase.storage
              .from('untalk')
              .remove([storagePath]);
        } catch (e) {
          debugPrint('Gagal menghapus file story: $e');
        }
      }

      _currentItems.removeAt(_currentItemIndex);

      if (!mounted) return;

      if (_currentItems.isNotEmpty) {
        if (_currentItemIndex >= _currentItems.length) {
          _currentItemIndex = _currentItems.length - 1;
        }

        setState(() {
          _isDeleting = false;
        });

        _startStory();
      } else {
        setState(() {
          _isDeleting = false;
        });

        _nextUser();
      }
    } catch (e) {
      debugPrint('Gagal menghapus story: $e');

      if (!mounted) return;

      setState(() {
        _isDeleting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menghapus story'),
        ),
      );
    }
  }

  String _formatTimeAgo(dynamic createdAt) {
    DateTime? date;

    if (createdAt is Timestamp) {
      date = createdAt.toDate();
    } else if (createdAt is DateTime) {
      date = createdAt;
    } else if (createdAt is String) {
      date = DateTime.tryParse(createdAt);
    }

    if (date == null) return '';

    final difference = DateTime.now().difference(date);

    if (difference.inSeconds < 60) {
      return 'Baru saja';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} menit yang lalu';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours} jam yang lalu';
    }

    return '${difference.inDays} hari yang lalu';
  }

  String _getUsername() {
    final group = widget.stories[_currentStoryIndex];

    return group['username']?.toString() ??
        group['name']?.toString() ??
        _currentStory['username']?.toString() ??
        _currentStory['name']?.toString() ??
        'Pengguna';
  }

  String _getAvatar() {
    final group = widget.stories[_currentStoryIndex];

    return group['avatarUrl']?.toString() ??
        group['photoUrl']?.toString() ??
        _currentStory['avatarUrl']?.toString() ??
        '';
  }

  String _getMediaUrl() {
    final story = _currentStory;
    final type = story['type']?.toString() ?? 'image';

    if (type == 'video') {
      return story['videoUrl']?.toString() ??
          story['mediaUrl']?.toString() ??
          '';
    }

    return story['imageUrl']?.toString() ??
        story['mediaUrl']?.toString() ??
        '';
  }

  Widget _buildProgressBars() {
    return Row(
      children: List.generate(_currentItems.length, (index) {
        double value = 0;

        if (index < _currentItemIndex) {
          value = 1;
        } else if (index == _currentItemIndex) {
          value = _progressController.value;
        }

        return Expanded(
          child: Container(
            height: 3,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(10),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildMedia() {
    final type = _currentStory['type']?.toString() ?? 'image';

    if (type == 'video') {
      final controller = _videoController;

      if (controller == null ||
          !controller.value.isInitialized) {
        return const Center(
          child: CircularProgressIndicator(
            color: Colors.white,
          ),
        );
      }

      return Center(
        child: AspectRatio(
          aspectRatio: controller.value.aspectRatio,
          child: VideoPlayer(controller),
        ),
      );
    }

    final url = _getMediaUrl();

    if (url.isEmpty) {
      return const Center(
        child: Icon(
          Icons.broken_image,
          color: Colors.white,
          size: 50,
        ),
      );
    }

    return Center(
      child: Image.network(
        url,
        fit: BoxFit.contain,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;

          return const Center(
            child: CircularProgressIndicator(
              color: Colors.white,
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return const Center(
            child: Icon(
              Icons.broken_image,
              color: Colors.white,
              size: 50,
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    final avatar = _getAvatar();
    final timeAgo = _formatTimeAgo(
      _currentStory['createdAt'],
    );

    return Row(
      children: [
        CircleAvatar(
          radius: 19,
          backgroundColor: Colors.grey.shade700,
          backgroundImage: avatar.isNotEmpty
              ? NetworkImage(avatar)
              : null,
          child: avatar.isEmpty
              ? const Icon(
                  Icons.person,
                  color: Colors.white,
                )
              : null,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _getUsername(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              if (timeAgo.isNotEmpty)
                Text(
                  timeAgo,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 11,
                  ),
                ),
            ],
          ),
        ),
        if (_isMyStory)
          IconButton(
            onPressed: _isDeleting || _isLoading
                ? null
                : _deleteCurrentStory,
            icon: _isDeleting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(
                    Icons.delete_outline,
                    color: Colors.white,
                  ),
          ),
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
    );
  }

  Widget _buildReactionBar() {
    if (_isMyStory) {
      return const SizedBox.shrink();
    }

    return Align(
      alignment: Alignment.centerRight,
      child: IconButton(
        onPressed: _isReacting ? null : _toggleReaction,
        icon: Icon(
          _hasReacted
              ? Icons.favorite
              : Icons.favorite_border,
          color: _hasReacted
              ? Colors.redAccent
              : Colors.white,
          size: 30,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.stories.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text(
            'Tidak ada story',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: _handleTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildMedia(),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.55),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.45),
                    ],
                    stops: const [
                      0,
                      0.2,
                      0.7,
                      1,
                    ],
                  ),
                ),
              ),
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      10,
                      10,
                      10,
                      0,
                    ),
                    child: AnimatedBuilder(
                      animation: _progressController,
                      builder: (context, child) {
                        return _buildProgressBars();
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    child: _buildHeader(),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.only(
                      right: 15,
                      bottom: 15,
                    ),
                    child: _buildReactionBar(),
                  ),
                ],
              ),
              if (_isLoading)
                const Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
