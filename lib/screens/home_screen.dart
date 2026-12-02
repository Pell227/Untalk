import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:facebook/screens/notification.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../components/feed_list.dart';
import '../components/storybar.dart';
import '../models/post_model.dart';
import '../services/media_firestore_service.dart';
import '../services/supabase_storage_service.dart';
import '../utils/theme_controller.dart';
import '../widgets/posts/create_post_box.dart';
import 'create_post_screen.dart';
<<<<<<< HEAD
import 'create_story_screen.dart';
import 'edit_post_screen.dart';
=======
import 'create_reels_screen.dart';
import 'reels_screen.dart';

typedef _Json = Map<String, dynamic>;
typedef _MediaItem = Map<String, String>;
>>>>>>> 8df7173fb051cd801bd9f37f3cc9b7fb271553eb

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

  bool _isLoadingPosts = true;

  String? _profileName;
  String? _profileAvatar;

  User? get _currentUser => _auth.currentUser;

  String get _currentUserName {
    if (_profileName != null && _profileName!.trim().isNotEmpty) {
      return _profileName!;
    }

<<<<<<< HEAD
    final displayName = _currentUser?.displayName;

    if (displayName != null && displayName.trim().isNotEmpty) {
      return displayName;
    }

    return _currentUser?.email?.split('@').first ?? 'Pengguna';
=======
    return name != null && name.trim().isNotEmpty ? name : 'Pengguna';
>>>>>>> 8df7173fb051cd801bd9f37f3cc9b7fb271553eb
  }

  String? get _currentUserAvatar {
    if (_profileAvatar != null && _profileAvatar!.trim().isNotEmpty) {
      return _profileAvatar;
    }

    return _currentUser?.photoURL;
  }

  CollectionReference<_Json> get _userLikedPosts {
    return _firestore
        .collection('users')
        .doc(_currentUser!.uid)
        .collection('likedPosts');
  }

  CollectionReference<_Json> get _userSavedPosts {
    return _firestore
        .collection('users')
        .doc(_currentUser!.uid)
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
      final doc = await _firestore
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      if (data != null) {
        final name = data['name']?.toString();
        final altName = data['altName']?.toString();
        final photoUrl = data['photoUrl']?.toString();
        final avatarUrl = data['avatarUrl']?.toString();

        final resolvedName =
            name != null && name.trim().isNotEmpty
                ? name
                : altName != null && altName.trim().isNotEmpty
                    ? altName
                    : user.displayName;

        final resolvedAvatar =
            photoUrl != null && photoUrl.trim().isNotEmpty
                ? photoUrl
                : avatarUrl != null && avatarUrl.trim().isNotEmpty
                    ? avatarUrl
                    : user.photoURL;

        if (!mounted) return;

        setState(() {
          _profileName = resolvedName;
          _profileAvatar = resolvedAvatar;
        });
      }
    } catch (error) {
      debugPrint('Gagal mengambil profil pengguna: $error');
    }
  }

  Future<String> _getPostUserName(User user) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      final name = data?['name']?.toString();
      final altName = data?['altName']?.toString();

      if (name != null && name.trim().isNotEmpty) {
        return name;
      }

      if (altName != null && altName.trim().isNotEmpty) {
        return altName;
      }

      if (user.displayName != null &&
          user.displayName!.trim().isNotEmpty) {
        return user.displayName!;
      }

      return user.email?.split('@').first ?? 'Pengguna';
    } catch (error) {
      return user.displayName ??
          user.email?.split('@').first ??
          'Pengguna';
    }
  }

  Future<String?> _getPostUserAvatar(User user) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      final photoUrl = data?['photoUrl']?.toString();
      final avatarUrl = data?['avatarUrl']?.toString();

      if (photoUrl != null && photoUrl.trim().isNotEmpty) {
        return photoUrl;
      }

      if (avatarUrl != null && avatarUrl.trim().isNotEmpty) {
        return avatarUrl;
      }

      return user.photoURL;
    } catch (error) {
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

<<<<<<< HEAD
  Future<void> _openCreateStory() async {
    if (_currentUser == null) {
=======
  Future<void> _openCreateReel() async {
    final user = _currentUser;

    if (user == null) {
>>>>>>> 8df7173fb051cd801bd9f37f3cc9b7fb271553eb
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

<<<<<<< HEAD
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateStoryScreen(),
=======
    final createdReelId = await Navigator.push<String?>(
      context,
      MaterialPageRoute(
        builder: (_) => CreateReelScreen(
          creatorId: user.uid,
          creatorUsername: _currentUserName,
          avatarUrl: _currentUserAvatar,
        ),
      ),
    );

    if (!mounted || createdReelId == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ReelsScreen(onlyCreatedReels: true, initialReelId: createdReelId),
>>>>>>> 8df7173fb051cd801bd9f37f3cc9b7fb271553eb
      ),
    );
  }

  void _showCreateMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor:
          themeNotifier.value == ThemeMode.dark
              ? const Color(0xFF242526)
              : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: themeNotifier,
          builder: (context, mode, child) {
            final dark = mode == ThemeMode.dark;
            final textColor = dark ? Colors.white : Colors.black;
            final subtitleColor =
                dark ? Colors.white70 : Colors.black54;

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
                          color: dark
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
                        _showMessage(
                          'Fitur Reel akan ditambahkan.',
                        );
                      },
                    ),
                  ],
                ),
<<<<<<< HEAD
              ),
            );
          },
=======
                const SizedBox(height: 20),
                const Text(
                  'Buat Konten',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE8F0FE),
                    child: Icon(Icons.grid_on, color: Color(0xFF1877F2)),
                  ),
                  title: const Text(
                    'Post',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Bagikan foto dan cerita kamu'),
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
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Bagikan momen selama 24 jam'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showMessage('Fitur pembuatan Story akan ditambahkan.');
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFCE8EC),
                    child: Icon(Icons.video_library, color: Color(0xFFF3425F)),
                  ),
                  title: const Text(
                    'Reel',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Bagikan video pendek'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _openCreateReel();
                  },
                ),
              ],
            ),
          ),
>>>>>>> 8df7173fb051cd801bd9f37f3cc9b7fb271553eb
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

        likedPostIds = results[0].docs.map((doc) => doc.id).toSet();
        savedPostIds = results[1].docs.map((doc) => doc.id).toSet();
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

  Future<void> _addPost(String content, List<String> mediaPaths) async {
    final user = _currentUser;

    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      throw Exception('Pengguna belum login.');
    }

    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty && mediaPaths.isEmpty) {
      return;
    }

    try {
<<<<<<< HEAD
      final postUserName = await _getPostUserName(user);
      final postUserAvatar = await _getPostUserAvatar(user);

      final List<Map<String, String>> uploadedMedia =
          mediaPaths.isEmpty
              ? []
              : await _mediaService.uploadPostMedia(
                  mediaPaths: mediaPaths,
                  authorId: user.uid,
                );
=======
      final List<_MediaItem> uploadedMedia = mediaPaths.isEmpty
          ? []
          : await _mediaService.uploadPostMedia(
              mediaPaths: mediaPaths,
              authorId: user.uid,
            );
>>>>>>> 8df7173fb051cd801bd9f37f3cc9b7fb271553eb

      final imageUrls = uploadedMedia
          .where((item) => item['type'] == 'image')
          .map((item) => item['url']!)
          .toList();

      final now = DateTime.now();
      final post = PostModel(
        id: '',
        userId: user.uid,
<<<<<<< HEAD
        userName: postUserName,
        avatarUrl: postUserAvatar,
        content: content.trim(),
=======
        userName: _currentUserName,
        avatarUrl: _currentUserAvatar,
        content: trimmedContent,
>>>>>>> 8df7173fb051cd801bd9f37f3cc9b7fb271553eb
        media: uploadedMedia,
        imageUrls: imageUrls,
        createdAt: now,
      );

      final _Json postPayload = {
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
      if (!mounted) return;

      _showMessage('Gagal membuat postingan: $error');
      rethrow;
    }
  }

  Future<void> _editPost(
    PostModel post,
    String content,
    List<Map<String, String>> existingMedia,
    List<String> newMediaPaths,
  ) async {
    final user = _currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    if (post.userId != user.uid) {
      throw Exception('Kamu tidak memiliki izin mengedit post ini.');
    }

    if (content.trim().isEmpty &&
        existingMedia.isEmpty &&
        newMediaPaths.isEmpty) {
      throw Exception('Post tidak boleh kosong.');
    }

    List<Map<String, String>> uploadedMedia = [];

    try {
      if (newMediaPaths.isNotEmpty) {
        uploadedMedia = await _mediaService.uploadPostMedia(
          mediaPaths: newMediaPaths,
          authorId: user.uid,
        );
      }

      final updatedMedia = [
        ...existingMedia,
        ...uploadedMedia,
      ];

      final imageUrls = updatedMedia
          .where((item) => item['type'] == 'image')
          .map((item) => item['url']!)
          .toList();

      final retainedUrls = updatedMedia
          .map((item) => item['url'])
          .whereType<String>()
          .toSet();

      final removedUrls = <String>{};

      for (final item in post.media) {
        final url = item['url'];

        if (url != null &&
            url.isNotEmpty &&
            !retainedUrls.contains(url)) {
          removedUrls.add(url);
        }
      }

      for (final url in post.imageUrls) {
        if (url.isNotEmpty && !retainedUrls.contains(url)) {
          removedUrls.add(url);
        }
      }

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

      if (removedUrls.isNotEmpty) {
        try {
          await _storageService.deleteMultipleMedia(
            removedUrls.toList(),
          );
        } catch (error) {
          _showMessage(
            'Post berhasil diperbarui, tetapi sebagian media lama gagal dihapus.',
          );
          return;
        }
      }

      _showMessage('Postingan berhasil diperbarui!');
    } catch (error) {
      if (uploadedMedia.isNotEmpty) {
        try {
          final uploadedUrls = uploadedMedia
              .map((item) => item['url'])
              .whereType<String>()
              .toList();

          await _storageService.deleteMultipleMedia(uploadedUrls);
        } catch (_) {}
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

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditPostScreen(
          post: post,
          userName: _currentUserName,
          avatarUrl: _currentUserAvatar,
          onSave: (
            content,
            existingMedia,
            newMediaPaths,
          ) {
            return _editPost(
              post,
              content,
              existingMedia,
              newMediaPaths,
            );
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
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Hapus', style: TextStyle(color: Colors.red)),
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

      mediaUrls.addAll(post.imageUrls.where((url) => url.trim().isNotEmpty));

      await _firestore.collection('posts').doc(post.id).delete();

      await _userLikedPosts.doc(post.id).delete();
      await _userSavedPosts.doc(post.id).delete();

      if (mounted) {
        setState(() {
          _posts.removeWhere((item) => item.id == post.id);
        });
      }

      try {
        await _storageService.deleteMultipleMedia(mediaUrls.toList());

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

          return {'isLiked': false, 'likeCount': nextCount};
        } else {
          final nextCount = currentCount + 1;
          transaction.set(likedRef, {
            'postId': post.id,
            'createdAt': FieldValue.serverTimestamp(),
          });
          transaction.update(postRef, {'likeCount': nextCount});

          return {'isLiked': true, 'likeCount': nextCount};
        }
      });

      if (!mounted) return;

      final isLikedNow = result['isLiked'] as bool? ?? false;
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
      final isSavedNow = await _firestore.runTransaction<bool>((
        transaction,
      ) async {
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
      });

      if (!mounted) return;

      setState(() {
        final index = _posts.indexWhere((item) => item.id == post.id);

        if (index == -1) return;

        _posts[index] = _posts[index].copyWith(isSaved: isSavedNow);
      });
    } catch (error) {
      _showMessage('Gagal memperbarui Save: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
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
                        colors: [
                          Color(0xFFAB1FCA),
                          Color(0xFFF87572),
                        ],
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
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  );
                },
                icon: Icon(
                  Icons.notifications_none,
                  color: textColor,
                ),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: EdgeInsets.zero,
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
=======
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: _showCreateMenu,
          icon: const Icon(Icons.add, color: Colors.black, size: 30),
          tooltip: 'Buat konten',
        ),
        title: const Text(
          'Untalk',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
            icon: const Icon(Icons.notifications_none, color: Colors.black),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            const Storybar(),
            const Divider(height: 1, thickness: 0.5, color: Color(0xFFEEEEEE)),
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
                  ? const Center(child: CircularProgressIndicator())
                  : FeedList(
                      posts: _posts,
                      onLike: _toggleLike,
                      onSave: _toggleSave,
                      onDelete: _deletePost,
                      currentUserName: _currentUserName,
>>>>>>> 8df7173fb051cd801bd9f37f3cc9b7fb271553eb
                    ),
                  ),
                ),
                if (_isLoadingPosts)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 40,
                    ),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: isDark
                            ? Colors.white
                            : const Color(0xFF1877F2),
                      ),
                    ),
                  )
                else
                  FeedList(
                    posts: _posts,
                    onLike: _toggleLike,
                    onSave: _toggleSave,
                    onEdit: _openEditPost,
                    onDelete: _deletePost,
                    currentUserName: _currentUserName,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
