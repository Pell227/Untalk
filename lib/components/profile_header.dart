import 'package:flutter/material.dart';

import '../services/follow_service.dart';

class ProfileHeader extends StatelessWidget {
  final String uid;
  final String displayName;
  final String altName;
  final String bio;
  final String coverUrl;
  final String photoUrl;
  final Color placeholderColor;
  final int postsCount;
  final VoidCallback onFollowersTap;
  final VoidCallback onFollowingTap;

  const ProfileHeader({
    super.key,
    required this.uid,
    required this.displayName,
    required this.altName,
    required this.bio,
    required this.coverUrl,
    required this.photoUrl,
    required this.placeholderColor,
    this.postsCount = 0,
    required this.onFollowersTap,
    required this.onFollowingTap,
  });

  static const Color primaryColor = Color(0xFFAB1FCA);

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final followService = FollowService();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // COVER PHOTO
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              height: 250,
              width: double.infinity,
              decoration: BoxDecoration(
                color: placeholderColor,
                image: DecorationImage(
                  image: NetworkImage(coverUrl),
                  fit: BoxFit.cover,
                  onError: (_, _) {},
                ),
              ),
            ),
            Positioned(
              left: 22,
              bottom: -55,
              child: CircleAvatar(
                radius: 75,
                backgroundColor: placeholderColor,
                backgroundImage: NetworkImage(photoUrl),
              ),
            ),
          ],
        ),

        const SizedBox(height: 60),

        // PROFILE INFORMATION
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                displayName,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              if (altName.isNotEmpty)
                Text(
                  altName,
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),

              if (bio.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  bio,
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    color: onSurface,
                  ),
                ),
              ],

              const SizedBox(height: 22),

              // PROFILE STATISTICS
              Row(
                children: [
                  // POSTS
                  Expanded(
                    child: _buildStat(label: 'Posts', count: postsCount),
                  ),

                  // FOLLOWERS
                  Expanded(
                    child: StreamBuilder<int>(
                      stream: followService.watchFollowersCount(uid),
                      builder: (context, snapshot) {
                        return _buildClickableStat(
                          label: 'Followers',
                          count: snapshot.data ?? 0,
                          onTap: onFollowersTap,
                        );
                      },
                    ),
                  ),

                  // FOLLOWING
                  Expanded(
                    child: StreamBuilder<int>(
                      stream: followService.watchFollowingCount(uid),
                      builder: (context, snapshot) {
                        return _buildClickableStat(
                          label: 'Following',
                          count: snapshot.data ?? 0,
                          onTap: onFollowingTap,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // STATISTIK YANG TIDAK BISA DIKLIK
  Widget _buildStat({required String label, required int count}) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  // STATISTIK YANG BISA DIKLIK
  Widget _buildClickableStat({
    required String label,
    required int count,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Column(
            children: [
              Text(
                count.toString(),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
