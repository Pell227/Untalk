import 'package:flutter/material.dart';

class ProfileHeader extends StatelessWidget {
  final String displayName;
  final String altName;
  final String bio;
  final String coverUrl;
  final String photoUrl;
  final Color placeholderColor;

  const ProfileHeader({
    super.key,
    required this.displayName,
    required this.altName,
    required this.bio,
    required this.coverUrl,
    required this.photoUrl,
    required this.placeholderColor,
  });

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                ),
              ),
            ),
            Positioned(
              left: 22,
              bottom: -55,
              child: Container(
                decoration: const BoxDecoration(shape: BoxShape.circle),
                child: CircleAvatar(
                  radius: 75,
                  backgroundColor: placeholderColor,
                  backgroundImage: NetworkImage(photoUrl),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 60),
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
            ],
          ),
        ),
      ],
    );
  }
}
