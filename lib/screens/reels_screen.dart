import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../models/reels_model.dart';
import '../services/follow_service.dart';
import '../widgets/posts/comment_section.dart';

typedef _Json = Map<String, dynamic>;

class ReelsScreen extends StatefulWidget {
  final bool onlyCreatedReels;
  final String? initialReelId;
  final bool isActive;

  const ReelsScreen({
    super.key,
    this.onlyCreatedReels = false,
    this.initialReelId,
    this.isActive = true,
  });

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  final FollowService _followService = FollowService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Set<String> _followedCreators = {};
  Set<String> _likedReelIds = {};
  Set<String> _savedReelIds = {};

  @override
  void initState() {
    super.initState();
    _loadUserReelReactions();
    _loadFollowedCreators();
  }

  Future<void> _loadUserReelReactions() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    try {
      final results = await Future.wait([
        _firestore.collection('users').doc(uid).collection('likedReels').get(),
        _firestore.collection('users').doc(uid).collection('savedReels').get(),
      ]);

      if (!mounted) return;
      setState(() {
        _likedReelIds = results[0].docs.map((doc) => doc.id).toSet();
        _savedReelIds = results[1].docs.map((doc) => doc.id).toSet();
      });
    } catch (e) {
      debugPrint('Gagal memuat reaksi reels: $e');
    }
  }

  Future<void> _loadFollowedCreators() async {
    try {
      final savedFollowed = await _followService.getFollowedCreators();
      if (!mounted) return;
      setState(() => _followedCreators = savedFollowed);
    } catch (e) {
      debugPrint('Gagal memuat data follow dari Firestore: $e');
    }
  }

  Future<void> _toggleFollow(ReelModel reel) async {
    final key = reel.creatorUsername.isNotEmpty
        ? reel.creatorUsername
        : reel.creatorId;
    if (key.isEmpty) return;

    try {
      final updated = await _followService.toggleFollowCreator(key);
      if (!mounted) return;
      setState(() => _followedCreators = updated);
    } catch (e) {
      debugPrint('Error _toggleFollow: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui status follow: $e')),
      );
    }
  }

  Future<void> _toggleLikeReel(String reelId, int fallbackCount) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu.')),
      );
      return;
    }

    final reelRef = _firestore.collection('reels').doc(reelId);
    final likedRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('likedReels')
        .doc(reelId);

    try {
      final likedNow = await _firestore.runTransaction<bool>((tx) async {
        final likedSnap = await tx.get(likedRef);
        final reelSnap = await tx.get(reelRef);
        final count =
            (reelSnap.data()?['likeCount'] as num?)?.toInt() ?? fallbackCount;

        if (likedSnap.exists) {
          tx.delete(likedRef);
          tx.update(reelRef, {'likeCount': count > 0 ? count - 1 : 0});
          return false;
        } else {
          tx.set(likedRef, {
            'reelId': reelId,
            'createdAt': FieldValue.serverTimestamp(),
          });
          tx.update(reelRef, {'likeCount': count + 1});
          return true;
        }
      });

      if (!mounted) return;
      setState(() {
        if (likedNow) {
          _likedReelIds.add(reelId);
        } else {
          _likedReelIds.remove(reelId);
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memperbarui Love: $e')));
    }
  }

  Future<void> _toggleSaveReel(String reelId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu.')),
      );
      return;
    }

    final savedRef = _firestore
        .collection('users')
        .doc(uid)
        .collection('savedReels')
        .doc(reelId);

    try {
      final savedNow = await _firestore.runTransaction<bool>((tx) async {
        final snap = await tx.get(savedRef);
        if (snap.exists) {
          tx.delete(savedRef);
          return false;
        } else {
          tx.set(savedRef, {
            'reelId': reelId,
            'createdAt': FieldValue.serverTimestamp(),
          });
          return true;
        }
      });

      if (!mounted) return;
      setState(() {
        if (savedNow) {
          _savedReelIds.add(reelId);
        } else {
          _savedReelIds.remove(reelId);
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memperbarui Save: $e')));
    }
  }

  void _openComments(String reelId) {
    final currentName = _auth.currentUser?.displayName;
    final userName = (currentName != null && currentName.trim().isNotEmpty)
        ? currentName.trim()
        : 'Pengguna';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CommentSection(currentUserName: userName, postId: reelId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Color(0xFFAB1FCA), Color(0xFFF87572)],
          ).createShader(bounds),
          child: const Text(
            'Reels',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ),
      body: _buildReelsStreamBody(),
    );
  }

  Widget _buildReelsStreamBody() {
    return StreamBuilder<QuerySnapshot<_Json>>(
      stream: _firestore
          .collection('reels')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Gagal memuat reels: ${snapshot.error}',
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada reel yang diunggah.',
              style: TextStyle(color: Colors.white70),
            ),
          );
        }

        return PageView.builder(
          scrollDirection: Axis.vertical,
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();
            final reelId = doc.id;
            final creatorId = (data['creatorId'] as String?)?.trim() ?? '';
            final creatorName =
                (data['creatorUsername'] as String?)?.trim().isNotEmpty == true
                ? (data['creatorUsername'] as String).trim()
                : 'Pengguna';
            final caption = (data['caption'] as String?)?.trim() ?? '';
            final videoUrl = (data['videoUrl'] as String?)?.trim() ?? '';
            final likeCount = (data['likeCount'] as num?)?.toInt() ?? 0;
            final isLiked = _likedReelIds.contains(reelId);
            final isSaved = _savedReelIds.contains(reelId);
            final isFollowing =
                _followedCreators.contains(creatorName) ||
                _followedCreators.contains(creatorId);

            return Stack(
              fit: StackFit.expand,
              children: [
                _ReelVideoPlayer(videoUrl: videoUrl, isActive: widget.isActive),
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.65),
                        ],
                        stops: const [0.6, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '@$creatorName',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: isFollowing
                                        ? null
                                        : const LinearGradient(
                                            colors: [
                                              Color(0xFFAB1FCA),
                                              Color(0xFFF87572),
                                            ],
                                          ),
                                    color: isFollowing ? Colors.white24 : null,
                                    borderRadius: BorderRadius.circular(20),
                                    border: isFollowing
                                        ? Border.all(color: Colors.white54)
                                        : null,
                                  ),
                                  child: ElevatedButton(
                                    onPressed: () => _toggleFollow(
                                      ReelModel(
                                        id: reelId,
                                        code: '',
                                        creatorId: creatorId,
                                        creatorUsername: creatorName,
                                        videoUrl: videoUrl,
                                        caption: caption,
                                        isFollowing: isFollowing,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      shadowColor: Colors.transparent,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                    child: Text(
                                      isFollowing ? 'Following' : 'Follow',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (caption.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                caption,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () => _toggleLikeReel(reelId, likeCount),
                            icon: Icon(
                              isLiked ? Icons.favorite : Icons.favorite_border,
                              color: isLiked ? Colors.redAccent : Colors.white,
                              size: 30,
                            ),
                          ),
                          Text(
                            '$likeCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          IconButton(
                            onPressed: () => _openComments(reelId),
                            icon: const Icon(
                              Icons.chat_bubble_outline,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 12),
                          IconButton(
                            onPressed: () => _toggleSaveReel(reelId),
                            icon: Icon(
                              isSaved ? Icons.bookmark : Icons.bookmark_border,
                              color: isSaved ? Colors.amber : Colors.white,
                              size: 28,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ReelVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final bool isActive;

  const _ReelVideoPlayer({required this.videoUrl, required this.isActive});

  @override
  State<_ReelVideoPlayer> createState() => _ReelVideoPlayerState();
}

class _ReelVideoPlayerState extends State<_ReelVideoPlayer> {
  VideoPlayerController? _controller;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  @override
  void didUpdateWidget(covariant _ReelVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      final controller = _controller;
      if (controller != null && controller.value.isInitialized) {
        if (widget.isActive) {
          controller.play();
        } else {
          controller.pause();
        }
        if (mounted) setState(() {});
      }
    }
  }

  Future<void> _initPlayer() async {
    if (widget.videoUrl.isEmpty) {
      setState(() => _hasError = true);
      return;
    }

    try {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.videoUrl),
      );
      _controller = controller;
      await controller.initialize();
      await controller.setLooping(true);
      if (widget.isActive) {
        await controller.play();
      }
      if (!mounted) return;
      setState(() {});
    } catch (_) {
      if (!mounted) return;
      setState(() => _hasError = true);
    }
  }

  Future<void> _togglePlay() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      await controller.play();
    }
    if (mounted) setState(() {});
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
        color: Colors.black,
        alignment: Alignment.center,
        child: const Text(
          'Video tidak dapat diputar',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    if (controller == null || !controller.value.isInitialized) {
      return Container(
        color: Colors.black,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: Colors.white),
      );
    }

    return GestureDetector(
      onTap: _togglePlay,
      child: Container(
        color: Colors.black,
        alignment: Alignment.center,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AspectRatio(
              aspectRatio: controller.value.aspectRatio,
              child: VideoPlayer(controller),
            ),
            if (!controller.value.isPlaying)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(
                  color: Colors.black45,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 48,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
