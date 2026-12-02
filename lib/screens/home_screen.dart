import 'dart:async';

import 'package:facebook/screens/notification.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../components/feed_list.dart';
import '../components/storybar.dart';
import '../models/post_model.dart';
import '../services/media_firestore_service.dart';
import '../services/supabase_storage_service.dart';
import '../widgets/posts/create_post_box.dart';
import 'create_post_screen.dart';
import './chat_list.dart';
import '../services/notification_service.dart';
import 'create_reels_screen.dart';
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
  final SupabaseStorageService _storageService =
      SupabaseStorageService();
  final NotificationService _notificationService = NotificationService();

  bool _isLoadingPosts = true;

  User? get _currentUser => _auth.currentUser;

  String get _currentUserName {
    final name = _currentUser?.displayName;

    return name != null && name.trim().isNotEmpty
        ? name
        : 'Pengguna';
  }

  String? get _currentUserAvatar => _currentUser?.photoURL;

  CollectionReference<Map<String, dynamic>> get _userLikedPosts {
    return _firestore
        .collection('users')
        .doc(_currentUser!.uid)
        .collection('likedPosts');
  }

  CollectionReference<Map<String, dynamic>> get _userSavedPosts {
    return _firestore
        .collection('users')
        .doc(_currentUser!.uid)
        .collection('savedPosts');
  }

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _openCreatePost() async {
    final user = _currentUser;

    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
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

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateStoryScreen(),
      ),
    );
  }

  void _showCreateMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (sheetContext) {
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
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Buat Konten',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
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
                  title: const Text(
                    'Post',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Bagikan foto dan cerita kamu',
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
                  title: const Text(
                    'Story',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Bagikan momen selama 24 jam',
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
                  title: const Text(
                    'Reel',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Bagikan video pendek',
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showMessage(
                      'Fitur Reel akan ditambahkan.',
                    );
                  },
                ),
              ],
            ),
          ),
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

      setState(() {
        _isLoadingPosts = false;
      });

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

    if (content.trim().isEmpty && mediaPaths.isEmpty) {
      return;
    }

    try {
      final List<Map<String, String>> uploadedMedia =
          mediaPaths.isEmpty
              ? []
              : await _mediaService.uploadPostMedia(
                  mediaPaths: mediaPaths,
                  authorId: user.uid,
                );

      final imageUrls = uploadedMedia
          .where((item) => item['type'] == 'image')
          .map((item) => item['url']!)
          .toList();

      final post = PostModel(
        id: '',
        userId: user.uid,
        userName: _currentUserName,
        avatarUrl: _currentUserAvatar,
        content: content.trim(),
        media: uploadedMedia,
        imageUrls: imageUrls,
        createdAt: DateTime.now(),
      );

      final document = await _firestore
          .collection('posts')
          .add(post.toMap());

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
      if (!mounted) return;

      _showMessage('Gagal membuat postingan: $error');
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
      _showMessage(
        'Kamu tidak memiliki izin mengedit post ini.',
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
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
                .map((item) => item['url']!)
                .toList();

            await _firestore
                .collection('posts')
                .doc(post.id)
                .update({
              'content': content.trim(),
              'media': updatedMedia,
              'imageUrls': imageUrls,
              'updatedAt': FieldValue.serverTimestamp(),
            });

            if (!mounted) return;

            setState(() {
              final index = _posts.indexWhere(
                (item) => item.id == post.id,
              );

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
      _showMessage(
        'Kamu tidak memiliki izin menghapus post ini.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Postingan?'),
          content: const Text(
            'Postingan ini akan dihapus secara permanen. '
            'Kamu yakin ingin melanjutkan?',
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

      await _firestore
          .collection('posts')
          .doc(post.id)
          .delete();

      await _userLikedPosts.doc(post.id).delete();
      await _userSavedPosts.doc(post.id).delete();

      unawaited(_notificationService.deleteForPost(post.id));

      if (!mounted) return;
      setState(() {
        _posts.removeWhere((item) => item.id == post.id);
      });

      if (mediaUrls.isNotEmpty) {
        try {
          await _storageService.deleteMultipleMedia(mediaUrls.toList());
        } catch (error) {
          _showMessage(
            'Post berhasil dihapus, tetapi sebagian media gagal dihapus dari Storage.',
          );
          return;
        }
      if (mounted) {
        setState(() {
          _posts.removeWhere((item) => item.id == post.id);
        });
      }

      try {
        await _storageService.deleteMultipleMedia(
          mediaUrls.toList(),
        );

        _showMessage('Postingan berhasil dihapus.');
      } catch (error) {
        _showMessage(
          'Post berhasil dihapus, tetapi sebagian media gagal dihapus dari Storage.',
        );
      }
    } catch (error) {
      _showMessage('Gagal menghapus postingan: $error');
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
      final isLikedNow = await _firestore.runTransaction<bool>(
        (transaction) async {
          final postSnapshot = await transaction.get(postRef);
          final likedSnapshot = await transaction.get(likedRef);

          if (!postSnapshot.exists) {
            throw Exception('Postingan tidak ditemukan.');
          }

          final currentCount =
              (postSnapshot.data()?['likeCount'] as num?)
                      ?.toInt() ??
                  0;

          if (likedSnapshot.exists) {
            transaction.delete(likedRef);

            transaction.update(postRef, {
              'likeCount': currentCount > 0
                  ? currentCount - 1
                  : 0,
            });

            return false;
          } else {
            transaction.set(likedRef, {
              'postId': post.id,
              'createdAt': FieldValue.serverTimestamp(),
            });

            transaction.update(postRef, {
              'likeCount': currentCount + 1,
            });

            return true;
          }
        },
      );

      final isLikedNow = result['isLiked'] as bool? ?? false;

      unawaited(
        _notificationService.syncLike(
          postId: post.id,
          postOwnerId: post.userId,
          isLiked: isLikedNow,
          actorName: _currentUserName,
        ),
      );

      if (!mounted) return;
      final syncedCount =
          (result['likeCount'] as num?)?.toInt() ?? post.likeCount;
      if (!mounted) return;

      setState(() {
        final index =
            _posts.indexWhere((item) => item.id == post.id);

        if (index == -1) return;

        final current = _posts[index];

        _posts[index] = current.copyWith(
          isLiked: isLikedNow,
          likeCount: isLikedNow
              ? current.likeCount + 1
              : (current.likeCount - 1)
                  .clamp(0, 1 << 31)
                  .toInt(),
        );
      });
    } catch (error) {
      _showMessage('Gagal memperbarui Love: $error');
    }
  }

  Future<void> _toggleSave(PostModel post) async {
    final user = _currentUser;

    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    final savedRef = _userSavedPosts.doc(post.id);

    try {
      final isSavedNow = await _firestore.runTransaction<bool>(
        (transaction) async {
          final savedSnapshot = await transaction.get(savedRef);

          if (savedSnapshot.exists) {
            transaction.delete(savedRef);
            return false;
          } else {
            transaction.set(savedRef, {
              'postId': post.id,
              'createdAt': FieldValue.serverTimestamp(),
            });

            return true;
          }
        },
      );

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
      _showMessage('Gagal memperbarui Save: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: _showCreateMenu,
          icon: const Icon(
            Icons.add,
            color: Colors.black,
            size: 30,
          ),
          tooltip: 'Buat konten',
        ),
        title: ShaderMask(
          shaderCallback: (bounds) {
            return const LinearGradient(
              colors: [
                Color(0xFFAB1FCA),
                Color(0xFFF87572),
              ],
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
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationsScreen(),
                ),
              );
            },
            icon: const Icon(
              Icons.notifications_none,
              color: Colors.black,
            ),
            title: isDark
                ? const Text(
                    'Untalk',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  )
                : ShaderMask(
                    shaderCallback: (bounds) {
                      return const LinearGradient(
                        colors: [Color(0xFFAB1FCA), Color(0xFFF87572)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ).createShader(bounds);
                    },
                    child: const Text(
                      'Untalk',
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
                icon: Icon(Icons.notifications_none, color: textColor),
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
                icon: Icon(Icons.chat_bubble_outline, color: textColor),
                tooltip: 'Chat',
              ),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            children: [
              const Storybar(),
              const Divider(
                height: 1,
                thickness: 0.5,
                color: Color(0xFFEEEEEE),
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
              if (_isLoadingPosts)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                )
              else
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
    );
  }
}
