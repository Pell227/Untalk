import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../components/friend_list_tile.dart';
import '../models/user_model.dart';
import '../services/follow_service.dart';
import 'user_profile_screen.dart';

enum FollowListType { followers, following }

class FollowListScreen extends StatefulWidget {
  final String uid;
  final FollowListType type;

  const FollowListScreen({super.key, required this.uid, required this.type});

  @override
  State<FollowListScreen> createState() => _FollowListScreenState();
}

class _FollowListScreenState extends State<FollowListScreen> {
  final FollowService _followService = FollowService();

  Set<String> _followedUsers = {};
  bool _isLoadingFollow = true;
  final Set<String> _processingUsers = {};

  @override
  void initState() {
    super.initState();
    _loadFollowedUsers();
  }

  Future<void> _loadFollowedUsers() async {
    try {
      final followed = await _followService.getFollowedCreators();

      if (!mounted) return;

      setState(() {
        _followedUsers = followed;
        _isLoadingFollow = false;
      });
    } catch (e) {
      debugPrint('Gagal memuat following: $e');

      if (!mounted) return;

      setState(() => _isLoadingFollow = false);
    }
  }

  Future<void> _toggleFollow(String targetUid) async {
    if (_processingUsers.contains(targetUid)) return;

    setState(() => _processingUsers.add(targetUid));

    try {
      final updated = await _followService.toggleFollowCreator(targetUid);

      if (!mounted) return;

      setState(() {
        _followedUsers = updated;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memperbarui Follow: $e')));
    } finally {
      if (mounted) {
        setState(() => _processingUsers.remove(targetUid));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFollowers = widget.type == FollowListType.followers;

    final title = isFollowers ? 'Followers' : 'Following';

    final stream = isFollowers
        ? _followService.watchFollowers(widget.uid)
        : _followService.watchFollowing(widget.uid);

    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<List<String>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Gagal memuat daftar akun.'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final userIds = snapshot.data ?? [];

          if (userIds.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 65,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isFollowers
                        ? 'Belum ada followers.'
                        : 'Belum mengikuti siapa pun.',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: userIds.length,
            itemBuilder: (context, index) {
              final userId = userIds[index];

              return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                future: FirebaseFirestore.instance
                    .collection('users')
                    .doc(userId)
                    .get(),
                builder: (context, userSnapshot) {
                  if (userSnapshot.hasError ||
                      (userSnapshot.hasData && !userSnapshot.data!.exists)) {
                    return const SizedBox.shrink();
                  }

                  if (!userSnapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  final data = userSnapshot.data!.data();

                  if (data == null) {
                    return const SizedBox.shrink();
                  }

                  final user = UserModel.fromMap(userSnapshot.data!.id, data);

                  final isFollowing = _followedUsers.contains(user.uid);

                  final isProcessing = _processingUsers.contains(user.uid);

                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: FriendListTile(
                            name: user.name,
                            photoUrl: user.photoUrl,
                            subtitle: user.altName,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      UserProfileScreen(uid: user.uid),
                                ),
                              );
                            },
                          ),
                        ),
                        SizedBox(
                          width: 100,
                          height: 36,
                          child: ElevatedButton(
                            onPressed: _isLoadingFollow || isProcessing
                                ? null
                                : () => _toggleFollow(user.uid),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isFollowing
                                  ? Colors.white
                                  : const Color(0xFFAB1FCA),
                              foregroundColor: isFollowing
                                  ? const Color(0xFFAB1FCA)
                                  : Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                                side: const BorderSide(
                                  color: Color(0xFFAB1FCA),
                                ),
                              ),
                            ),
                            child: isProcessing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    isFollowing ? 'Following' : 'Follow',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
