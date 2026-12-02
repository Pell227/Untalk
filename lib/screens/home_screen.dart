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
import '../utils/theme_controller.dart';
import '../widgets/posts/create_post_box.dart';
import 'create_post_screen.dart';
import './chat_list.dart';
import '../services/notification_service.dart';
import 'create_reels_screen.dart';
import 'create_story_screen.dart';
import 'edit_post_screen.dart';
import 'reels_screen.dart';

typedef _Json = Map<String, dynamic>;
typedef _MediaItem = Map<String, String>;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<PostModel> _posts = <PostModel>[];

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final MediaFirestoreService _mediaService = MediaFirestoreService();
  final SupabaseStorageService _storageService =
      SupabaseStorageService();
  final NotificationService _notificationService = NotificationService();

  bool _isLoadingPosts = true;
  String? _profileName;
  String? _profileAvatar;

  User? get _currentUser => _auth.currentUser;

  String get _currentUserName {
    final profileName = _profileName;
    if (profileName != null && profileName.trim().isNotEmpty) {
      return profileName;
    }

    final displayName = _currentUser?.displayName;
    if (displayName != null && displayName.trim().isNotEmpty) {
      return displayName;
    }

    return _currentUser?.email?.split('@').first ?? 'Pengguna';
  }

  String? get _currentUserAvatar {
    final profileAvatar = _profileAvatar;
    if (profileAvatar != null && profileAvatar.trim().isNotEmpty) {
      return profileAvatar;
    }

    return _currentUser?.photoURL;
  }

  CollectionReference<_Json> get _userLikedPosts {
    final user = _currentUser;
    if (user == null) {
      throw StateError('Pengguna belum login.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('likedPosts');
  }

  CollectionReference<_Json> get _userSavedPosts {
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
    _loadCurrentUserProfile();
    _loadPosts();
  }

  Future<void> _loadCurrentUserProfile() async {
    final user = _currentUser;
    if (user == null) return;

    try {
      final document = await _firestore.collection('users').doc(user.uid).get();
      final data = document.data();
      if (data == null) return;

      final name = data['name']?.toString();
      final altName = data['altName']?.toString();
      final photoUrl = data['photoUrl']?.toString();
      final avatarUrl = data['avatarUrl']?.toString();

      final resolvedName = name != null && name.trim().isNotEmpty
          ? name
          : altName != null && altName.trim().isNotEmpty
          ? altName
          : user.displayName;

      final resolvedAvatar = photoUrl != null && photoUrl.trim().isNotEmpty
          ? photoUrl
          : avatarUrl != null && avatarUrl.trim().isNotEmpty
          ? avatarUrl
          : user.photoURL;

      if (!mounted) return;
      setState(() {
        _profileName = resolvedName;
        _profileAvatar = resolvedAvatar;
      });
    } catch (error) {
      debugPrint('Gagal mengambil profil pengguna: $error');
    }
  }

  Future<String> _getPostUserName(User user) async {
    try {
      final document = await _firestore.collection('users').doc(user.uid).get();
      final data = document.data();
      final name = data?['name']?.toString();
      final altName = data?['altName']?.toString();

      if (name != null && name.trim().isNotEmpty) return name;
      if (altName != null && altName.trim().isNotEmpty) return altName;

      final displayName = user.displayName;
      if (displayName != null && displayName.trim().isNotEmpty) {
        return displayName;
      }

      return user.email?.split('@').first ?? 'Pengguna';
    } catch (error) {
      debugPrint('Gagal mengambil nama pembuat post: $error');
      return user.displayName ?? user.email?.split('@').first ?? 'Pengguna';
    }
  }

  Future<String?> _getPostUserAvatar(User user) async {
    try {
      final document = await _firestore.collection('users').doc(user.uid).get();
      final data = document.data();
      final photoUrl = data?['photoUrl']?.toString();
      final avatarUrl = data?['avatarUrl']?.toString();

      if (photoUrl != null && photoUrl.trim().isNotEmpty) return photoUrl;
      if (avatarUrl != null && avatarUrl.trim().isNotEmpty) return avatarUrl;
      return user.photoURL;
    } catch (error) {
      debugPrint('Gagal mengambil foto profil pembuat post: $error');
      return user.photoURL;
    }
  }

  Future<void> _openCreatePost() async {
    final user = _currentUser;
    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    await _loadCurrentUserProfile();
    if (!mounted) return;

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
      MaterialPageRoute<void>(builder: (_) => const CreateStoryScreen()),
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
        builder: (_) =>
            ReelsScreen(onlyCreatedReels: true, initialReelId: createdReelId),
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: themeNotifier,
          builder: (context, mode, child) {
            final isDark = mode == ThemeMode.dark;
            final textColor = isDark ? Colors.white : Colors.black;
            final subtitleColor = isDark ? Colors.white70 : Colors.black54;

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
                        child: Icon(Icons.grid_on, color: Color(0xFF1877F2)),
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

      Set<String> likedPostIds = <String>{};
      Set<String> savedPostIds = <String>{};

      if (_currentUser != null) {
        final results = await Future.wait([
          _userLikedPosts.get(),
          _userSavedPosts.get(),
        ]);

        likedPostIds = results[0].docs.map((document) => document.id).toSet();
        savedPostIds = results[1].docs.map((document) => document.id).toSet();
      }

      final loadedPosts = snapshot.docs.map((document) {
        return PostModel.fromMap(
          document.id,
          document.data(),
          isLiked: likedPostIds.contains(document.id),
          isSaved: savedPostIds.contains(document.id),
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

  Future<void> _addPost(String content, List<String> mediaPaths) async {
    final user = _currentUser;
    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      throw Exception('Pengguna belum login.');
    }

    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty && mediaPaths.isEmpty) return;

    List<_MediaItem> uploadedMedia = <_MediaItem>[];

    try {
      final postUserName = await _getPostUserName(user);
      final postUserAvatar = await _getPostUserAvatar(user);

      if (mediaPaths.isNotEmpty) {
        uploadedMedia = await _mediaService.uploadPostMedia(
          mediaPaths: mediaPaths,
          authorId: user.uid,
        );
      }

      final imageUrls = uploadedMedia
          .where((item) => item['type'] == 'image')
          .map((item) => item['url'])
          .whereType<String>()
          .toList();

      final now = DateTime.now();
      final post = PostModel(
        id: '',
        userId: user.uid,
        userName: postUserName,
        avatarUrl: postUserAvatar,
        content: trimmedContent,
        media: uploadedMedia,
        imageUrls: imageUrls,
        createdAt: now,
      );

      final postPayload = <String, dynamic>{
        ...post.toMap(),
        'authorId': user.uid,
        'caption': trimmedContent,
        if (imageUrls.isNotEmpty) 'imageUrl': imageUrls.first,
      };

      final document = await _firestore.collection('posts').add(postPayload);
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
      if (uploadedMedia.isNotEmpty) {
        try {
          final uploadedUrls = uploadedMedia
              .map((item) => item['url'])
              .whereType<String>()
              .toList();
          if (uploadedUrls.isNotEmpty) {
            await _storageService.deleteMultipleMedia(uploadedUrls);
          }
        } catch (cleanupError) {
          debugPrint('Gagal membersihkan media post: $cleanupError');
        }
      }

      if (mounted) _showMessage('Gagal membuat postingan: $error');
      rethrow;
    }
  }

  Future<void> _editPost(
    PostModel post,
    String content,
    List<_MediaItem> existingMedia,
    List<String> newMediaPaths,
  ) async {
    final user = _currentUser;
    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    if (post.userId != user.uid) {
      throw Exception('Kamu tidak memiliki izin mengedit post ini.');
    }

    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty &&
        existingMedia.isEmpty &&
        newMediaPaths.isEmpty) {
      throw Exception('Post tidak boleh kosong.');
    }

    List<_MediaItem> uploadedMedia = <_MediaItem>[];
    var postWasUpdated = false;

    try {
      if (newMediaPaths.isNotEmpty) {
        uploadedMedia = await _mediaService.uploadPostMedia(
          mediaPaths: newMediaPaths,
          authorId: user.uid,
        );
      }

      final updatedMedia = <_MediaItem>[...existingMedia, ...uploadedMedia];

      final imageUrls = updatedMedia
          .where((item) => item['type'] == 'image')
          .map((item) => item['url'])
          .whereType<String>()
          .toList();

      final retainedUrls = updatedMedia
          .map((item) => item['url'])
          .whereType<String>()
          .where((url) => url.isNotEmpty)
          .toSet();

      final removedUrls = <String>{};
      for (final item in post.media) {
        final url = item['url'];
        if (url != null && url.isNotEmpty && !retainedUrls.contains(url)) {
          removedUrls.add(url);
        }
      }
      for (final url in post.imageUrls) {
        if (url.isNotEmpty && !retainedUrls.contains(url)) {
          removedUrls.add(url);
        }
      }

      await _firestore.collection('posts').doc(post.id).update({
        'content': trimmedContent,
        'caption': trimmedContent,
        'media': updatedMedia,
        'imageUrls': imageUrls,
        'imageUrl': imageUrls.isNotEmpty
            ? imageUrls.first
            : FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      postWasUpdated = true;

      if (!mounted) return;
      setState(() {
        final index = _posts.indexWhere((item) => item.id == post.id);
        if (index != -1) {
          _posts[index] = _posts[index].copyWith(
            content: trimmedContent,
            media: updatedMedia,
            imageUrls: imageUrls,
          );
        }
      });

      if (removedUrls.isNotEmpty) {
        try {
          await _storageService.deleteMultipleMedia(removedUrls.toList());
        } catch (error) {
          _showMessage(
            'Post berhasil diperbarui, tetapi sebagian media lama gagal dihapus.',
          );
          return;
        }
      }

      _showMessage('Postingan berhasil diperbarui!');
    } catch (error) {
      // Hapus media baru hanya jika penyimpanan post ke Firestore gagal.
      if (!postWasUpdated && uploadedMedia.isNotEmpty) {
        try {
          final uploadedUrls = uploadedMedia
              .map((item) => item['url'])
              .whereType<String>()
              .toList();
          if (uploadedUrls.isNotEmpty) {
            await _storageService.deleteMultipleMedia(uploadedUrls);
          }
        } catch (cleanupError) {
          debugPrint('Gagal membersihkan media hasil edit: $cleanupError');
        }
      }
      rethrow;
    }
  }

  Future<void> _openEditPost(PostModel post) async {
    final user = _currentUser;
    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    if (post.userId != user.uid) {
      _showMessage('Kamu tidak memiliki izin mengedit post ini.');
      return;
    }

    await _loadCurrentUserProfile();
    if (!mounted) return;

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => EditPostScreen(
          post: post,
          userName: _currentUserName,
          avatarUrl: _currentUserAvatar,
          onSave: (content, existingMedia, newMediaPaths) {
            return _editPost(post, content, existingMedia, newMediaPaths);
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
      _showMessage('Kamu tidak memiliki izin menghapus post ini.');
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
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      final mediaUrls = <String>{};
      for (final item in post.media) {
        final url = item['url'];
        if (url != null && url.trim().isNotEmpty) {
          mediaUrls.add(url);
        }
      }
      mediaUrls.addAll(post.imageUrls.where((url) => url.trim().isNotEmpty));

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
          await _storageService.deleteMultipleMedia(mediaUrls.toList());
        } catch (error) {
          _showMessage(
            'Post berhasil dihapus, tetapi sebagian media gagal dihapus dari Storage.',
          );
          return;
        }
      }

      _showMessage('Postingan berhasil dihapus.');
    } catch (error) {
      if (mounted) _showMessage('Gagal menghapus postingan: $error');
    }
  }

  Future<void> _toggleLike(PostModel post) async {
    if (_currentUser == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    final postRef = _firestore.collection('posts').doc(post.id);
    final likedRef = _userLikedPosts.doc(post.id);

    try {
      final result = await _firestore.runTransaction<_Json>((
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
          final nextCount = currentCount > 0 ? currentCount - 1 : 0;
          transaction.delete(likedRef);
          transaction.update(postRef, {'likeCount': nextCount});
          return <String, dynamic>{'isLiked': false, 'likeCount': nextCount};
        }

        final nextCount = currentCount + 1;
        transaction.set(likedRef, {
          'postId': post.id,
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.update(postRef, {'likeCount': nextCount});
        return <String, dynamic>{'isLiked': true, 'likeCount': nextCount};
      });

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

      setState(() {
        final index = _posts.indexWhere((item) => item.id == post.id);
        if (index == -1) return;

        _posts[index] = _posts[index].copyWith(
          isLiked: isLikedNow,
          likeCount: syncedCount,
        );
      });
    } catch (error) {
      if (mounted) _showMessage('Gagal memperbarui Love: $error');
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
        final index = _posts.indexWhere((item) => item.id == post.id);
        if (index == -1) return;
        _posts[index] = _posts[index].copyWith(isSaved: isSavedNow);
      });
    } catch (error) {
      if (mounted) _showMessage('Gagal memperbarui Save: $error');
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
        final surfaceColor = isDark ? const Color(0xFF242526) : Colors.white;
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
              icon: Icon(Icons.add, color: textColor, size: 30),
              tooltip: 'Buat konten',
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
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                const Storybar(),
                Divider(height: 1, thickness: 0.5, color: dividerColor),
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
                                ? Colors.white
                                : const Color(0xFF1877F2),
                          ),
                        )
                      : FeedList(
                          posts: _posts,
                          onLike: _toggleLike,
                          onSave: _toggleSave,
                          onEdit: _openEditPost,
                          onDelete: _deletePost,
                          currentUserName: _currentUserName,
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
