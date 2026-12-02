import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../components/friend_list_tile.dart';
import '../services/follow_service.dart';
import 'user_profile_screen.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final FollowService _followService = FollowService();

  static const Color primaryColor = Color(0xFFAB1FCA);

  String? get _currentUid {
    return FirebaseAuth.instance.currentUser?.uid;
  }

  void _openUserProfile(String uid) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UserProfileScreen(uid: uid)),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(
                color: Color(0xFFF9E8FA),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.people_outline_rounded,
                size: 48,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Belum ada pengikut',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Ketika seseorang mengikuti akun kamu, '
              'mereka akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFollowerTile(String followerUid) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(followerUid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const SizedBox.shrink();
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final userData = snapshot.data!.data();

        if (userData == null) {
          return const SizedBox.shrink();
        }

        final name = (userData['name'] ?? 'Pengguna UNTALK').toString();
        final altName = (userData['altName'] ?? '').toString();
        final photoUrl = (userData['photoUrl'] ?? '').toString();
        final bio = (userData['bio'] ?? '').toString();

        final subtitle = altName.isNotEmpty
            ? altName
            : (bio.isNotEmpty ? bio : 'Pengikut UNTALK');

        return FriendListTile(
          key: ValueKey('follower-$followerUid'),
          name: name,
          photoUrl: photoUrl.isNotEmpty ? photoUrl : null,
          subtitle: subtitle,
          onTap: () => _openUserProfile(followerUid),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = _currentUid;

    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Silakan login terlebih dahulu.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Pengikut',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<List<String>>(
        stream: _followService.watchFollowers(uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Gagal memuat daftar pengikut.'));
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: primaryColor),
            );
          }

          final followers = snapshot.data ?? [];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Text(
                  'Pengikut (${followers.length})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              Expanded(
                child: followers.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: followers.length,
                        itemBuilder: (context, index) {
                          return _buildFollowerTile(followers[index]);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
