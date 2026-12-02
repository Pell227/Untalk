import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../components/profile_header.dart';
import '../components/profile_latest_post_card.dart';
import '../services/follow_service.dart';
import 'follow_list_screen.dart';

typedef _Json = Map<String, dynamic>;

class UserProfileScreen extends StatefulWidget {
  final String uid;

  const UserProfileScreen({super.key, required this.uid});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final FollowService _followService = FollowService();

  bool _isFollowing = false;
  bool _isLoadingFollow = true;
  bool _isProcessing = false;

  static const Color primaryColor = Color(0xFFAB1FCA);

  static const String _defaultCover = 'https://www.ledr.com/colours/white.htm';

  static const String _defaultAvatar =
      'https://i.pinimg.com/1200x/2c/47/d5/2c47d5dd5b532f83bb55c4cd6f5bd1ef.jpg';

  String? get _currentUid {
    return FirebaseAuth.instance.currentUser?.uid;
  }

  @override
  void initState() {
    super.initState();
    _loadFollowStatus();
  }

  Future<void> _loadFollowStatus() async {
    try {
      if (_currentUid == null) {
        if (!mounted) return;

        setState(() {
          _isLoadingFollow = false;
        });
        return;
      }

      final followed = await _followService.getFollowedCreators();

      if (!mounted) return;

      setState(() {
        _isFollowing = followed.contains(widget.uid);
        _isLoadingFollow = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingFollow = false;
      });

      debugPrint('Gagal memuat status Follow: $e');
    }
  }

  Future<void> _toggleFollow() async {
    if (_isProcessing || _currentUid == null) return;

    if (_currentUid == widget.uid) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final updated = await _followService.toggleFollowCreator(widget.uid);

      if (!mounted) return;

      setState(() {
        _isFollowing = updated.contains(widget.uid);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memperbarui Follow: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  List<String> _extractPostImageUrls(_Json data) {
    final urls = <String>[];

    // Format imageUrl
    final singleUrl = (data['imageUrl'] as String?)?.trim() ?? '';

    if (singleUrl.isNotEmpty) {
      urls.add(singleUrl);
    }

    // Format imageUrls
    final listUrls = data['imageUrls'];

    if (listUrls is List) {
      for (final item in listUrls) {
        if (item is String) {
          final clean = item.trim();

          if (clean.isNotEmpty && !urls.contains(clean)) {
            urls.add(clean);
          }
        }
      }
    }

    // Format media
    final mediaList = data['media'];

    if (mediaList is List) {
      for (final item in mediaList) {
        if (item is Map) {
          final type = (item['type'] as String?) ?? 'image';
          final clean = ((item['url'] as String?) ?? '').trim();

          if (type == 'image' && clean.isNotEmpty && !urls.contains(clean)) {
            urls.add(clean);
          }
        }
      }
    }

    return urls;
  }

  String _extractPostCaption(_Json data) {
    final caption = (data['caption'] as String?)?.trim() ?? '';

    if (caption.isNotEmpty) return caption;

    return (data['content'] as String?)?.trim() ?? '';
  }

  DateTime _extractCreatedAt(_Json data) {
    final raw = data['createdAt'];

    if (raw is Timestamp) {
      return raw.toDate();
    }

    if (raw is DateTime) {
      return raw;
    }

    if (raw is String) {
      final parsed = DateTime.tryParse(raw);

      if (parsed != null) {
        return parsed;
      }
    }

    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  String _formatDate(DateTime date) {
    if (date.millisecondsSinceEpoch == 0) {
      return 'Baru saja';
    }

    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = _currentUid;

    if (currentUid == null) {
      return const Scaffold(
        body: Center(child: Text('Silakan login terlebih dahulu.')),
      );
    }

    if (currentUid == widget.uid) {
      return const Scaffold(
        body: Center(child: Text('Ini adalah profil kamu sendiri.')),
      );
    }

    return StreamBuilder<DocumentSnapshot<_Json>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .snapshots(),
      builder: (context, userSnapshot) {
        if (userSnapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Gagal memuat profil.')),
          );
        }

        if (userSnapshot.connectionState == ConnectionState.waiting &&
            !userSnapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          return const Scaffold(
            body: Center(child: Text('Pengguna tidak ditemukan.')),
          );
        }

        final data = userSnapshot.data!.data() ?? {};

        final name = (data['name'] ?? 'Pengguna UNTALK').toString();
        final altName = (data['altName'] ?? '').toString();
        final bio = (data['bio'] ?? '').toString();

        final photoUrl = (data['photoUrl'] ?? '').toString().isNotEmpty
            ? data['photoUrl'].toString()
            : _defaultAvatar;

        final coverUrl = (data['coverUrl'] ?? '').toString().isNotEmpty
            ? data['coverUrl'].toString()
            : _defaultCover;

        return Scaffold(
          appBar: AppBar(title: Text(name)),
          body: SafeArea(
            child: StreamBuilder<QuerySnapshot<_Json>>(
              stream: FirebaseFirestore.instance
                  .collection('posts')
                  .where('authorId', isEqualTo: widget.uid)
                  .snapshots(),
              builder: (context, postsSnapshot) {
                if (postsSnapshot.hasError) {
                  return const Center(child: Text('Gagal memuat postingan.'));
                }

                final posts = postsSnapshot.data?.docs ?? [];

                final sortedPosts = [...posts]
                  ..sort((a, b) {
                    final dateA = _extractCreatedAt(a.data());
                    final dateB = _extractCreatedAt(b.data());

                    return dateB.compareTo(dateA);
                  });

                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ProfileHeader(
                        uid: widget.uid,
                        displayName: name,
                        altName: altName,
                        bio: bio,
                        coverUrl: coverUrl,
                        photoUrl: photoUrl,
                        placeholderColor: Colors.grey.shade300,
                        postsCount: posts.length,
                        onFollowersTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FollowListScreen(
                                uid: widget.uid,
                                type: FollowListType.followers,
                              ),
                            ),
                          );
                        },
                        onFollowingTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FollowListScreen(
                                uid: widget.uid,
                                type: FollowListType.following,
                              ),
                            ),
                          );
                        },
                      ),

                      // Tombol Follow / Following
                      if (currentUid != widget.uid)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isLoadingFollow || _isProcessing
                                  ? null
                                  : _toggleFollow,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _isFollowing
                                    ? Colors.white
                                    : primaryColor,
                                foregroundColor: _isFollowing
                                    ? primaryColor
                                    : Colors.white,
                                side: const BorderSide(color: primaryColor),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: _isLoadingFollow || _isProcessing
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      _isFollowing ? 'Following' : 'Follow',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ),

                      // Daftar postingan
                      if (postsSnapshot.connectionState ==
                              ConnectionState.waiting &&
                          !postsSnapshot.hasData)
                        const Padding(
                          padding: EdgeInsets.all(30),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (sortedPosts.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(30),
                          child: Center(child: Text('Belum ada postingan.')),
                        )
                      else
                        ...sortedPosts.map((post) {
                          final postData = post.data();

                          final imageUrls = _extractPostImageUrls(postData);

                          // Tetap menghitung semua postingan,
                          // tetapi kartu ini hanya menampilkan postingan
                          // yang memiliki gambar.
                          if (imageUrls.isEmpty) {
                            return const SizedBox.shrink();
                          }

                          final caption = _extractPostCaption(postData);

                          final date = _extractCreatedAt(postData);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: ProfileLatestPostCard(
                              displayName: name,
                              dateText: _formatDate(date),
                              avatarUrl: photoUrl,
                              imageUrl: imageUrls.first,
                              caption: caption,
                              cardColor: Theme.of(context).cardColor,
                              placeholderColor: Colors.grey.shade300,
                            ),
                          );
                        }),

                      const SizedBox(height: 24),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
