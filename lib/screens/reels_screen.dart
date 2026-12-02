import 'package:flutter/material.dart';

import '../models/reels_model.dart';
import '../services/follow_service.dart';
import '../services/reels_api_service.dart';

class ReelsScreen extends StatefulWidget {
  const ReelsScreen({super.key});

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  final ReelsApiService _reelsService = ReelsApiService();
  final FollowService _followService = FollowService();

  // Ganti atau tambah akun Instagram publik sesuai kebutuhan tab For You
  final List<String> _publicCreators = [
    'https://www.instagram.com/googleindonesia/',
  ];

  Set<String> _followedCreators = {};
  List<ReelModel> _forYouReels = [];
  List<ReelModel> _followingReels = [];

  bool _isLoadingForYou = true;
  bool _isLoadingFollowing = false;
  String? _errorForYou;
  String? _errorFollowing;

  @override
  void initState() {
    super.initState();
    _initFeed();
  }

  Future<void> _initFeed() async {
    try {
      final savedFollowed = await _followService.getFollowedCreators();
      if (!mounted) return;
      setState(() => _followedCreators = savedFollowed);
    } catch (e) {
      debugPrint('Gagal memuat data follow dari Firestore: $e');
    }

    await _loadForYou();
    await _loadFollowing();
  }

  Future<void> _loadForYou() async {
    if (!mounted) return;
    setState(() {
      _isLoadingForYou = true;
      _errorForYou = null;
    });

    try {
      final reels = await _reelsService.fetchForYouReels(
        publicCreators: _publicCreators,
        followedCreatorIds: _followedCreators,
      );
      if (!mounted) return;
      setState(() => _forYouReels = reels);
    } catch (e) {
      debugPrint('Error _loadForYou: $e');
      if (!mounted) return;
      setState(() => _errorForYou = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoadingForYou = false);
      }
    }
  }

  Future<void> _loadFollowing() async {
    if (_followedCreators.isEmpty) {
      if (!mounted) return;
      setState(() {
        _followingReels = [];
        _errorFollowing = null;
        _isLoadingFollowing = false;
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _isLoadingFollowing = true;
      _errorFollowing = null;
    });

    try {
      final reels = await _reelsService.fetchFollowingReels(
        followedCreatorIds: _followedCreators,
      );
      if (!mounted) return;
      setState(() => _followingReels = reels);
    } catch (e) {
      debugPrint('Error _loadFollowing: $e');
      if (!mounted) return;
      setState(() => _errorFollowing = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoadingFollowing = false);
      }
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

      setState(() {
        _followedCreators = updated;
        _forYouReels = _forYouReels.map((item) {
          final itemKey = item.creatorUsername.isNotEmpty
              ? item.creatorUsername
              : item.creatorId;
          return item.copyWith(
            isFollowing: _followedCreators.contains(itemKey),
          );
        }).toList();
      });

      await _loadFollowing();
    } catch (e) {
      debugPrint('Error _toggleFollow: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui status follow: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Reels'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'For You'),
              Tab(text: 'Following'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildFeedTab(
              reels: _forYouReels,
              isLoading: _isLoadingForYou,
              error: _errorForYou,
              emptyMessage: 'Belum ada video For You.',
              onRefresh: _loadForYou,
            ),
            _buildFeedTab(
              reels: _followingReels,
              isLoading: _isLoadingFollowing,
              error: _errorFollowing,
              emptyMessage: 'Belum ada kreator yang di-follow.',
              onRefresh: _loadFollowing,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedTab({
    required List<ReelModel> reels,
    required bool isLoading,
    required String? error,
    required String emptyMessage,
    required Future<void> Function() onRefresh,
  }) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(error, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: onRefresh,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (reels.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emptyMessage),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRefresh,
              child: const Text('Muat Ulang'),
            ),
          ],
        ),
      );
    }

    return PageView.builder(
      scrollDirection: Axis.vertical,
      itemCount: reels.length,
      itemBuilder: (context, index) {
        final reel = reels[index];
        return Container(
          color: Colors.black,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '@${reel.creatorUsername}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () => _toggleFollow(reel),
                    child: Text(reel.isFollowing ? 'Following' : 'Follow'),
                  ),
                ],
              ),
              if (reel.caption != null && reel.caption!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  reel.caption!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                reel.videoUrl,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.lightBlueAccent,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
