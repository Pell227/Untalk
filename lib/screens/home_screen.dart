
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:facebook/screens/notification.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../components/feed_list.dart';
import '../components/storybar.dart';
import '../models/post_model.dart';
import '../services/media_firestore_service.dart';
import '../services/notification_service.dart';
import '../services/supabase_storage_service.dart';
import '../utils/theme_controller.dart';
import '../widgets/posts/create_post_box.dart';
import './chat_list.dart';
import 'create_post_screen.dart';
import 'create_reels_screen.dart';
import 'reels_screen.dart';
import 'create_story_screen.dart';
import 'edit_post_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<PostModel> _posts = [];

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final MediaFirestoreService _mediaService = MediaFirestoreService();
  final SupabaseStorageService _storageService = SupabaseStorageService();
  final NotificationService _notificationService = NotificationService();

  bool _isLoadingPosts = true;

  User? get _currentUser => _auth.currentUser;

  String get _currentUserName {
    final name = _currentUser?.displayName;
    if (name != null && name.trim().isNotEmpty) return name;
    return _currentUser?.email?.split('@').first ?? 'Pengguna';
  }

  String? get _currentUserAvatar => _currentUser?.photoURL;

  CollectionReference<Map<String, dynamic>> get _userLikedPosts {
    final user = _currentUser;
    if (user == null) {
      throw StateError('Pengguna belum login.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('likedPosts');
  }

  CollectionReference<Map<String, dynamic>> get _userSavedPosts {
    final user = _currentUser;
    if (user == null) {
      throw StateError('Pengguna belum login.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('savedPosts');
  }

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _openCreatePost() async {
    if (_currentUser == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => CreatePostScreen(
          userName: _currentUserName,
          avatarUrl: _currentUserAvatar,
          onPost: _addPost,
        ),
      ),
    );
  }

  Future<void> _openCreateStory() async {
    if (_currentUser == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const CreateStoryScreen(),
      ),
    );
  }

  Future<void> _openCreateReel() async {
    final user = _currentUser;
    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    final createdReelId = await Navigator.push<String?>(
      context,
      MaterialPageRoute<String?>(
        builder: (_) => CreateReelScreen(
          creatorId: user.uid,
          creatorUsername: _currentUserName,
          avatarUrl: _currentUserAvatar,
        ),
      ),
    );

    if (!mounted || createdReelId == null) return;

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ReelsScreen(
          onlyCreatedReels: true,
          initialReelId: createdReelId,
        ),
      ),
    );
  }

  void _showCreateMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: themeNotifier.value == ThemeMode.dark
          ? const Color(0xFF242526)
          : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (sheetContext) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: themeNotifier,
          builder: (context, mode, child) {
            final isDark = mode == ThemeMode.dark;
            final textColor = isDark ? Colors.white : Colors.black;
            final subtitleColor =
                isDark ? Colors.white70 : Colors.black54;

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.grey.shade600
                              : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Buat Konten',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE8F0FE),
                        child: Icon(
                          Icons.grid_on,
                          color: Color(0xFF1877F2),
                        ),
                      ),
                      title: Text(
                        'Post',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      subtitle: Text(
                        'Bagikan foto dan cerita kamu',
                        style: TextStyle(color: subtitleColor),
                      ),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openCreatePost();
                      },
                    ),
                    ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE8F5E9),
                        child: Icon(
                          Icons.add_photo_alternate,
                          color: Color(0xFF45BD62),
                        ),
                      ),
                      title: Text(
                        'Story',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      subtitle: Text(
                        'Bagikan momen selama 24 jam',
                        style: TextStyle(color: subtitleColor),
                      ),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openCreateStory();
                      },
                    ),
                    ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFFCE8EC),
                        child: Icon(
                          Icons.video_library,
                          color: Color(0xFFF3425F),
                        ),
                      ),
                      title: Text(
                        'Reel',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      subtitle: Text(
                        'Bagikan video pendek',
                        style: TextStyle(color: subtitleColor),
                      ),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openCreateReel();
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _loadPosts() async {
    try {
      final snapshot = await _firestore
          .collection('posts')
          .orderBy('createdAt', descending: true)
          .get();

      final user = _currentUser;
      Set<String> likedPostIds = {};
      Set<String> savedPostIds = {};

      if (user != null) {
        final results = await Future.wait([
          _userLikedPosts.get(),
          _userSavedPosts.get(),
        ]);

        likedPostIds =
            results[0].docs.map((doc) => doc.id).toSet();
        savedPostIds =
            results[1].docs.map((doc) => doc.id).toSet();
      }

      final loadedPosts = snapshot.docs.map((doc) {
        return PostModel.fromMap(
          doc.id,
          doc.data(),
          isLiked: likedPostIds.contains(doc.id),
          isSaved: savedPostIds.contains(doc.id),
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        _posts
          ..clear()
          ..addAll(loadedPosts);
        _isLoadingPosts = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingPosts = false);
      _showMessage('Gagal mengambil postingan: $error');
    }
  }

  Future<void> _addPost(
    String content,
    List<String> mediaPaths,
  ) async {
    final user = _currentUser;
    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      throw Exception('Pengguna belum login.');
    }

    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty && mediaPaths.isEmpty) return;

    try {
      final uploadedMedia = mediaPaths.isEmpty
          ? <Map<String, String>>[]
          : await _mediaService.uploadPostMedia(
              mediaPaths: mediaPaths,
              authorId: user.uid,
            );

      final imageUrls = uploadedMedia
          .where((item) => item['type'] == 'image')
          .map((item) => item['url'])
          .whereType<String>()
          .toList();

      final post = PostModel(
        id: '',
        userId: user.uid,
        userName: _currentUserName,
        avatarUrl: _currentUserAvatar,
        content: trimmedContent,
        media: uploadedMedia,
        imageUrls: imageUrls,
        createdAt: DateTime.now(),
      );

      final document =
          await _firestore.collection('posts').add(post.toMap());

      if (!mounted) return;

      setState(() {
        _posts.insert(
          0,
          PostModel(
            id: document.id,
            userId: post.userId,
            userName: post.userName,
            avatarUrl: post.avatarUrl,
            content: post.content,
            media: post.media,
            imageUrls: post.imageUrls,
            createdAt: post.createdAt,
            likeCount: 0,
            isLiked: false,
            isSaved: false,
          ),
        );
      });

      _showMessage('Postingan berhasil dibagikan!');
    } catch (error) {
      if (mounted) {
        _showMessage('Gagal membuat postingan: $error');
      }
      rethrow;
    }
  }

  Future<void> _editPost(PostModel post) async {
    final user = _currentUser;
    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    if (post.userId != user.uid) {
      _showMessage('Kamu tidak memiliki izin mengedit post ini.');
      return;
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => EditPostScreen(
          post: post,
          userName: _currentUserName,
          avatarUrl: _currentUserAvatar,
          onSave: (
            String content,
            List<Map<String, String>> existingMedia,
            List<String> newMediaPaths,
          ) async {
            final uploadedMedia = newMediaPaths.isEmpty
                ? <Map<String, String>>[]
                : await _mediaService.uploadPostMedia(
                    mediaPaths: newMediaPaths,
                    authorId: user.uid,
                  );

            final updatedMedia = [
              ...existingMedia,
              ...uploadedMedia,
            ];

            final imageUrls = updatedMedia
                .where((item) => item['type'] == 'image')
                .map((item) => item['url'])
                .whereType<String>()
                .toList();

            await _firestore.collection('posts').doc(post.id).update({
              'content': content.trim(),
              'media': updatedMedia,
              'imageUrls': imageUrls,
              'updatedAt': FieldValue.serverTimestamp(),
            });

            if (!mounted) return;

            setState(() {
              final index =
                  _posts.indexWhere((item) => item.id == post.id);

              if (index != -1) {
                _posts[index] = _posts[index].copyWith(
                  content: content.trim(),
                  media: updatedMedia,
                  imageUrls: imageUrls,
                );
              }
            });

            _showMessage('Postingan berhasil diperbarui!');
          },
        ),
      ),
    );
  }

  Future<void> _deletePost(PostModel post) async {
    final user = _currentUser;
    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    if (post.userId != user.uid) {
      _showMessage('Kamu tidak memiliki izin menghapus postingan ini.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Postingan?'),
        content: const Text(
          'Postingan ini akan dihapus secara permanen. '
          'Kamu yakin ingin melanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final mediaUrls = <String>{};

      for (final item in post.media) {
        final url = item['url'];
        if (url != null && url.trim().isNotEmpty) {
          mediaUrls.add(url);
        }
      }

      mediaUrls.addAll(
        post.imageUrls.where((url) => url.trim().isNotEmpty),
      );

      await _firestore.collection('posts').doc(post.id).delete();
      await _userLikedPosts.doc(post.id).delete();
      await _userSavedPosts.doc(post.id).delete();

      unawaited(_notificationService.deleteForPost(post.id));

      if (!mounted) return;

      setState(() {
        _posts.removeWhere((item) => item.id == post.id);
      });

      if (mediaUrls.isNotEmpty) {
        try {
          await _storageService.deleteMultipleMedia(
            mediaUrls.toList(),
          );
        } catch (_) {
          _showMessage(
            'Postingan dihapus, tetapi sebagian media gagal dihapus dari Storage.',
          );
          return;
        }
      }

      _showMessage('Postingan berhasil dihapus.');
    } catch (error) {
      if (mounted) {
        _showMessage('Gagal menghapus postingan: $error');
      }
    }
  }

  Future<void> _toggleLike(PostModel post) async {
    final user = _currentUser;
    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    final postRef = _firestore.collection('posts').doc(post.id);
    final likedRef = _userLikedPosts.doc(post.id);

    try {
      final result =
          await _firestore.runTransaction<Map<String, dynamic>>((
        transaction,
      ) async {
        final postSnapshot = await transaction.get(postRef);
        final likedSnapshot = await transaction.get(likedRef);

        if (!postSnapshot.exists) {
          throw Exception('Postingan tidak ditemukan.');
        }

        final currentCount =
            (postSnapshot.data()?['likeCount'] as num?)?.toInt() ?? 0;

        if (likedSnapshot.exists) {
          final nextCount =
              currentCount > 0 ? currentCount - 1 : 0;

          transaction.delete(likedRef);
          transaction.update(postRef, {'likeCount': nextCount});

          return {
            'isLiked': false,
            'likeCount': nextCount,
          };
        }

        final nextCount = currentCount + 1;

        transaction.set(likedRef, {
          'postId': post.id,
          'createdAt': FieldValue.serverTimestamp(),
        });

        transaction.update(postRef, {'likeCount': nextCount});

        return {
          'isLiked': true,
          'likeCount': nextCount,
        };
      });

      final isLikedNow = result['isLiked'] as bool? ?? false;
      final likeCount = (result['likeCount'] as num?)?.toInt() ?? 0;

      unawaited(
        _notificationService.syncLike(
          postId: post.id,
          postOwnerId: post.userId,
          isLiked: isLikedNow,
          actorName: _currentUserName,
        ),
      );

      if (!mounted) return;

      setState(() {
        final index =
            _posts.indexWhere((item) => item.id == post.id);

        if (index == -1) return;

        _posts[index] = _posts[index].copyWith(
          isLiked: isLikedNow,
          likeCount: likeCount,
        );
      });
    } catch (error) {
      if (mounted) {
        _showMessage('Gagal memperbarui Love: $error');
      }
    }
  }

  Future<void> _toggleSave(PostModel post) async {
    if (_currentUser == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    final savedRef = _userSavedPosts.doc(post.id);

    try {
      final isSavedNow = await _firestore.runTransaction<bool>((
        transaction,
      ) async {
        final savedSnapshot = await transaction.get(savedRef);

        if (savedSnapshot.exists) {
          transaction.delete(savedRef);
          return false;
        }

        transaction.set(savedRef, {
          'postId': post.id,
          'createdAt': FieldValue.serverTimestamp(),
        });

        return true;
      });

      if (!mounted) return;

      setState(() {
        final index =
            _posts.indexWhere((item) => item.id == post.id);

        if (index == -1) return;

        _posts[index] = _posts[index].copyWith(
          isSaved: isSavedNow,
        );
      });
    } catch (error) {
      if (mounted) {
        _showMessage('Gagal memperbarui Save: $error');
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, child) {
        final isDark = mode == ThemeMode.dark;

        final backgroundColor = isDark
            ? const Color(0xFF18191A)
            : const Color(0xFFF0F2F5);

        final surfaceColor = isDark
            ? const Color(0xFF242526)
            : Colors.white;

        final textColor = isDark ? Colors.white : Colors.black;

        final dividerColor = isDark
            ? const Color(0xFF3A3B3C)
            : const Color(0xFFEEEEEE);

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: surfaceColor,
            elevation: 0,
            centerTitle: true,
            leading: IconButton(
              onPressed: _showCreateMenu,
              icon: Icon(
                Icons.add,
                color: textColor,
                size: 30,
              ),
              tooltip: 'Buat konten',
            ),
            title: isDark
                ? const Text(
                    'UNTALK',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  )
                : ShaderMask(
                    shaderCallback: (bounds) {
                      return const LinearGradient(
                        colors: [
                          Color(0xFFAB1FCA),
                          Color(0xFFF87572),
                        ],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ).createShader(bounds);
                    },
                    child: const Text(
                      'UNTALK',
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
            actions: [
              IconButton(
                onPressed: () {
                  Navigator.push<void>(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  );
                },
                icon: Icon(
                  Icons.notifications_none,
                  color: textColor,
                ),
                tooltip: 'Notifikasi',
              ),
              IconButton(
                onPressed: () {
                  Navigator.push<void>(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const ChatListScreen(),
                    ),
                  );
                },
                icon: Icon(
                  Icons.chat_bubble_outline,
                  color: textColor,
                ),
                tooltip: 'Chat',
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                const Storybar(),
                Divider(
                  height: 1,
                  thickness: 0.5,
                  color: dividerColor,
                ),
                GestureDetector(
                  onTap: _openCreatePost,
                  child: AbsorbPointer(
                    child: CreatePostBox(
                      userName: _currentUserName,
                      avatarUrl: _currentUserAvatar,
                      onTap: _openCreatePost,
                    ),
                  ),
                ),
                Expanded(
                  child: _isLoadingPosts
                      ? Center(
                          child: CircularProgressIndicator(
                            color: isDark
                                ? const Color(0xFFF87572)
                                : const Color(0xFFAB1FCA),
                          ),
                        )
                      : RefreshIndicator(
                          color: const Color(0xFFAB1FCA),
                          backgroundColor: surfaceColor,
                          onRefresh: _loadPosts,
                          child: ListView(
                            children: [
                              FeedList(
                                posts: _posts,
                                onLike: _toggleLike,
                                onSave: _toggleSave,
                                onEdit: _editPost,
                                onDelete: _deletePost,
                                currentUserName: _currentUserName,
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
