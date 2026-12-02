import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/media_picker_service.dart';
import '../utils/theme_controller.dart';
import 'storyup.dart';

class Storybar extends StatefulWidget {
  const Storybar({super.key});

  @override
  State<Storybar> createState() => _StorybarState();
}

class _StorybarState extends State<Storybar> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _isUploading = false;

  String get _bucket => 'untalk';

  Future<Map<String, dynamic>> _getCurrentUserData() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    final snapshot =
        await _firestore.collection('users').doc(user.uid).get();

    final data = snapshot.data() ?? {};

    final name = data['username'] ??
        data['name'] ??
        user.displayName ??
        'User';

    return {
      'userId': user.uid,
      'name': name.toString(),
      'username': name.toString(),
      'initial': name.toString().isNotEmpty
          ? name.toString()[0].toUpperCase()
          : 'U',
      'avatarUrl': data['photoUrl'] ??
          data['avatarUrl'] ??
          user.photoURL,
    };
  }

  String _getContentType(String extension) {
    const types = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
      'gif': 'image/gif',
      'heic': 'image/heic',
      'heif': 'image/heif',
      'mp4': 'video/mp4',
      'mov': 'video/quicktime',
      'm4v': 'video/x-m4v',
      'webm': 'video/webm',
      '3gp': 'video/3gpp',
      'avi': 'video/x-msvideo',
      'mkv': 'video/x-matroska',
    };

    final contentType = types[extension];

    if (contentType == null) {
      throw Exception('Format media tidak didukung.');
    }

    return contentType;
  }

  Future<void> pickStoryMedia() async {
    if (_isUploading) return;

    String? uploadedStoragePath;

    try {
      final selectedMedia = await MediaPickerService.pickMedia(
        context,
        allowMultiple: false,
      );

      if (!mounted || selectedMedia.isEmpty) return;

      setState(() {
        _isUploading = true;
      });

      final media = selectedMedia.first;
      final userData = await _getCurrentUserData();
      final file = File(media.path);

      if (!await file.exists()) {
        throw Exception('File media tidak ditemukan.');
      }

      final fileName = media.path.split(RegExp(r'[/\\]')).last;

      final extension = fileName.contains('.')
          ? fileName.split('.').last.toLowerCase()
          : '';

      final contentType = _getContentType(extension);
      final isVideo = contentType.startsWith('video/');

      final uniqueName =
          '${DateTime.now().millisecondsSinceEpoch}_'
          '${Random.secure().nextInt(999999)}.$extension';

      final storagePath =
          'stories/${userData['userId']}/$uniqueName';

      await _supabase.storage.from(_bucket).upload(
        storagePath,
        file,
        fileOptions: FileOptions(
          upsert: false,
          contentType: contentType,
        ),
      );

      uploadedStoragePath = storagePath;

      final mediaUrl = _supabase.storage
          .from(_bucket)
          .getPublicUrl(storagePath);

      final now = DateTime.now();

      await _firestore.collection('stories').add({
        ...userData,
        'mediaUrl': mediaUrl,
        'storagePath': storagePath,
        'type': isVideo ? 'video' : 'image',
        'caption': '',
        'createdAt': Timestamp.fromDate(now),
        'expiresAt': Timestamp.fromDate(
          now.add(const Duration(hours: 24)),
        ),
        'reactions': <String>[],
        'viewedBy': <String>[],
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Story berhasil diunggah!'),
        ),
      );
    } catch (e) {
      if (uploadedStoragePath != null) {
        try {
          await _supabase.storage
              .from(_bucket)
              .remove([uploadedStoragePath]);
        } catch (_) {}
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengunggah Story: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _groupStories(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
    Map<String, dynamic> currentUser,
  ) {
    final Map<String, Map<String, dynamic>> grouped = {};
    final currentUserId = currentUser['userId'].toString();

    for (final document in documents) {
      final data = document.data();
      final userId = data['userId']?.toString();

      if (userId == null || userId.isEmpty) continue;

      final viewedBy = data['viewedBy'];

      final hasViewed = viewedBy is List &&
          viewedBy.map((e) => e.toString()).contains(currentUserId);

      final createdAt = data['createdAt'];

      grouped.putIfAbsent(userId, () {
        final name = (data['username'] ??
                data['name'] ??
                'User')
            .toString();

        return {
          'userId': userId,
          'name': name,
          'initial': name.isNotEmpty
              ? name[0].toUpperCase()
              : 'U',
          'avatarUrl': data['avatarUrl'],
          'isMe': userId == currentUserId,
          'isViewed': true,
          'latestCreatedAt': createdAt,
          'items': <Map<String, dynamic>>[],
        };
      });

      grouped[userId]!['items'].add({
        'id': document.id,
        'userId': userId,
        'type': data['type'] ?? 'image',
        'imageUrl':
            data['type'] == 'image' ? data['mediaUrl'] : null,
        'videoUrl':
            data['type'] == 'video' ? data['mediaUrl'] : null,
        'mediaUrl': data['mediaUrl'],
        'storagePath': data['storagePath'],
        'caption': data['caption'] ?? '',
        'createdAt': createdAt,
        'expiresAt': data['expiresAt'],
        'reactions': data['reactions'] ?? <String>[],
        'viewedBy': viewedBy ?? <String>[],
      });

      final latestCreatedAt =
          grouped[userId]!['latestCreatedAt'] as Timestamp?;

      if (createdAt is Timestamp &&
          (latestCreatedAt == null ||
              createdAt.compareTo(latestCreatedAt) > 0)) {
        grouped[userId]!['latestCreatedAt'] = createdAt;
      }

      if (!hasViewed) {
        grouped[userId]!['isViewed'] = false;
      }
    }

    grouped.putIfAbsent(currentUserId, () {
      return {
        ...currentUser,
        'isMe': true,
        'isViewed': true,
        'latestCreatedAt': Timestamp(0, 0),
        'items': <Map<String, dynamic>>[],
      };
    });

    final result = grouped.values.toList();

    result.sort((a, b) {
      if (a['isMe'] == true && b['isMe'] != true) {
        return -1;
      }

      if (b['isMe'] == true && a['isMe'] != true) {
        return 1;
      }

      final aViewed = a['isViewed'] == true;
      final bViewed = b['isViewed'] == true;

      if (aViewed != bViewed) {
        return aViewed ? 1 : -1;
      }

      final aTime = a['latestCreatedAt'] as Timestamp?;
      final bTime = b['latestCreatedAt'] as Timestamp?;

      if (aTime == null || bTime == null) {
        return 0;
      }

      return bTime.compareTo(aTime);
    });

    return result;
  }

  Future<void> openStory(
    List<Map<String, dynamic>> displayedStories,
    int index,
  ) async {
    if (displayedStories[index]['items'].isEmpty) {
      await pickStoryMedia();
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Storyup(
          stories: displayedStories,
          initialIndex: index,
        ),
      ),
    );

    if (mounted) {
      setState(() {});
    }
  }

  Widget _buildStoryItem(
    Map<String, dynamic> story,
    int index,
    List<Map<String, dynamic>> displayedStories,
    bool isDark,
  ) {
    final isMe = story['isMe'] == true;
    final isViewed = story['isViewed'] == true;
    final avatarUrl = story['avatarUrl']?.toString();

    final surfaceColor =
        isDark ? const Color(0xFF242526) : Colors.white;

    final textColor =
        isDark ? Colors.white : const Color(0xFF1C1E21);

    final secondaryTextColor =
        isDark ? Colors.white60 : Colors.grey;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Column(
        children: [
          Stack(
            children: [
              GestureDetector(
                onTap: () {
                  if (isMe && (story['items'] as List).isEmpty) {
                    pickStoryMedia();
                  } else {
                    openStory(displayedStories, index);
                  }
                },
                child: Container(
                  width: 66,
                  height: 66,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: !isMe && !isViewed
                        ? const LinearGradient(
                            colors: [
                              Color(0xFFFFB800),
                              Color(0xFFFF3040),
                              Color(0xFFC13584),
                              Color(0xFF833AB4),
                            ],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          )
                        : null,
                    border: isMe || isViewed
                        ? Border.all(
                            color: isDark
                                ? Colors.grey.shade700
                                : Colors.grey.shade400,
                            width: 1.5,
                          )
                        : null,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      shape: BoxShape.circle,
                    ),
                    child: CircleAvatar(
                      backgroundColor: isDark
                          ? const Color(0xFF3A3B3C)
                          : Colors.blueGrey.shade100,
                      backgroundImage:
                          avatarUrl != null && avatarUrl.isNotEmpty
                              ? NetworkImage(avatarUrl)
                              : null,
                      child: avatarUrl == null || avatarUrl.isEmpty
                          ? Text(
                              story['initial'] as String,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
              if (isMe)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: GestureDetector(
                    onTap: _isUploading ? null : pickStoryMedia,
                    child: Container(
                      width: 23,
                      height: 23,
                      decoration: BoxDecoration(
                        color: const Color(0xFF3797EF),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: surfaceColor,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.add,
                        size: 17,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          SizedBox(
            width: 72,
            child: Text(
              isMe ? 'Your Story' : story['name'] as String,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: isViewed ? secondaryTextColor : textColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, child) {
        final isDark = mode == ThemeMode.dark;
        final textColor = isDark ? Colors.white : Colors.black87;

        if (user == null) {
          return SizedBox(
            height: 112,
            child: Center(
              child: Text(
                'Silakan login untuk melihat Story.',
                style: TextStyle(color: textColor),
              ),
            ),
          );
        }

        return FutureBuilder<Map<String, dynamic>>(
          future: _getCurrentUserData(),
          builder: (context, userSnapshot) {
            if (!userSnapshot.hasData) {
              return const SizedBox(
                height: 112,
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (userSnapshot.hasError) {
              return SizedBox(
                height: 112,
                child: Center(
                  child: Text(
                    'Gagal memuat data pengguna.',
                    style: TextStyle(color: textColor),
                  ),
                ),
              );
            }

            final currentUser = userSnapshot.data!;

            return StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: _firestore.collection('stories').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return SizedBox(
                    height: 112,
                    child: Center(
                      child: Text(
                        'Gagal memuat Story.',
                        style: TextStyle(color: textColor),
                      ),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const SizedBox(
                    height: 112,
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final now = Timestamp.now();

                final activeStories =
                    snapshot.data!.docs.where((document) {
                  final expiresAt = document.data()['expiresAt'];

                  return expiresAt is Timestamp &&
                      expiresAt.compareTo(now) > 0;
                }).toList();

                activeStories.sort((a, b) {
                  final aTime =
                      a.data()['createdAt'] as Timestamp?;

                  final bTime =
                      b.data()['createdAt'] as Timestamp?;

                  return (aTime?.compareTo(
                        bTime ?? Timestamp(0, 0),
                      ) ??
                      0);
                });

                final displayedStories = _groupStories(
                  activeStories,
                  currentUser,
                );

                return SizedBox(
                  height: 112,
                  child: Stack(
                    children: [
                      ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        itemCount: displayedStories.length,
                        itemBuilder: (context, index) {
                          return _buildStoryItem(
                            displayedStories[index],
                            index,
                            displayedStories,
                            isDark,
                          );
                        },
                      ),
                      if (_isUploading)
                        Positioned.fill(
                          child: Container(
                            color: Colors.black.withValues(
                              alpha: 0.25,
                            ),
                            child: const Center(
                              child: CircularProgressIndicator(),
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
    );
  }
}
