import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:facebook/screens/settings_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../components/account_actions_widget.dart';
import '../components/profile_header.dart';
import '../components/profile_latest_post_card.dart';
import '../components/profile_photo_grid.dart';
import '../models/user_model.dart';
import '../services/media_firestore_service.dart';
import '../services/user_service.dart';
import '../utils/share_helper.dart';
import '../utils/theme_controller.dart';
import 'edit_profile.dart';

typedef _Json = Map<String, dynamic>;

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const String _defaultCover =
      'https://static.wikitide.net/projectsekaiwiki/thumb/2/24/Kanade_56_trained_art.png/657px-Kanade_56_trained_art.png';
  static const String _defaultAvatar =
      'https://i.pinimg.com/736x/5a/27/63/5a2763acb129c48d154227267e0e3281.jpg';

  final _userService = UserService();
  final _mediaFirestoreService = MediaFirestoreService();
  final _picker = ImagePicker();

  bool _isUploadingPost = false;

  String? _streamUid;
  Stream<UserModel?>? _profileStream;
  Stream<QuerySnapshot<_Json>>? _postsStream;

  void _ensureStreams(String uid) {
    if (_streamUid == uid) return;
    _streamUid = uid;
    _profileStream = _userService.watchUser(uid);
    _postsStream = FirebaseFirestore.instance
        .collection('posts')
        .where('authorId', isEqualTo: uid)
        .snapshots();
  }

  Future<void> _handleUploadNewPhoto(String uid) async {
    if (_isUploadingPost) return;

    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _isUploadingPost = true);
    try {
      await _mediaFirestoreService.createPostImage(
        imageFile: File(picked.path),
        authorId: uid,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Foto berhasil diunggah!')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal mengunggah foto: $e')));
    } finally {
      if (mounted) setState(() => _isUploadingPost = false);
    }
  }

  String _formatDateId(DateTime? dt) {
    if (dt == null) return 'Baru saja';
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final m = (dt.month >= 1 && dt.month <= 12) ? months[dt.month - 1] : '';
    return '${dt.day} $m ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final onSurface = theme.colorScheme.onSurface;
    final cardColor = theme.cardColor;
    final placeholderColor = isDark ? Colors.grey[800]! : Colors.grey[300]!;
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Silakan login terlebih dahulu.')),
      );
    }

    _ensureStreams(currentUser.uid);

    return StreamBuilder<UserModel?>(
      stream: _profileStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('PROFILE STREAM ERROR: ${snapshot.error}');
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final profile = snapshot.data;
        final displayName = (profile?.name.isNotEmpty ?? false)
            ? profile!.name
            : (currentUser.displayName ??
                  currentUser.email?.split('@').first ??
                  'Pengguna UNTALK');
        final altName = profile?.altName ?? '';
        final bio = profile?.bio ?? '';
        final coverUrl =
            (profile?.coverUrl != null && profile!.coverUrl!.isNotEmpty)
            ? profile.coverUrl!
            : _defaultCover;
        final photoUrl =
            (profile?.photoUrl != null && profile!.photoUrl!.isNotEmpty)
            ? profile.photoUrl!
            : (currentUser.photoURL ?? _defaultAvatar);

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: onSurface),
            leading: IconButton(
              onPressed: _isUploadingPost
                  ? null
                  : () => _handleUploadNewPhoto(currentUser.uid),
              icon: _isUploadingPost
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: onSurface,
                      ),
                    )
                  : Icon(Icons.add, color: onSurface),
            ),
            actions: [
              ValueListenableBuilder<ThemeMode>(
                valueListenable: themeNotifier,
                builder: (context, mode, _) => IconButton(
                  tooltip: mode == ThemeMode.dark ? 'Light Mode' : 'Dark Mode',
                  icon: Icon(
                    mode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode,
                    color: onSurface,
                  ),
                  onPressed: toggleTheme,
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.menu, color: onSurface),
                onSelected: (value) {
                  if (value == 'edit') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const EditProfileScreen(),
                      ),
                    );
                  } else if (value == 'share') {
                    shareProfile(displayName);
                  } else if (value == 'theme') {
                    toggleTheme();
                  } else if (value == 'settings') {
                    Navigator.push(
                      context, 
                      MaterialPageRoute(
                        builder: (_) => const SettingsScreen(),
                        ),
                      );
                  } else if (value == 'account') {
                    AccountActionsWidget.show(context);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined),
                        SizedBox(width: 8),
                        Text('Edit Profile'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'share',
                    child: Row(
                      children: [
                        Icon(Icons.share_outlined),
                        SizedBox(width: 8),
                        Text('Share Profile'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'theme',
                    child: Row(
                      children: [
                        Icon(
                          isDark
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                        ),
                        const SizedBox(width: 8),
                        Text(isDark ? 'Light Mode' : 'Dark Mode'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'settings',
                    child: Row(
                      children: [
                        Icon(Icons.settings_outlined),
                        SizedBox(width: 8),
                        Text('Settings'),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'account',
                    child: Row(
                      children: [
                        Icon(
                          Icons.manage_accounts_outlined,
                          color: Color(0xFFAB1FCA),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Pengaturan Akun & Logout',
                          style: TextStyle(
                            color: Color(0xFFAB1FCA),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProfileHeader(
                    displayName: displayName,
                    altName: altName,
                    bio: bio,
                    coverUrl: coverUrl,
                    photoUrl: photoUrl,
                    placeholderColor: placeholderColor,
                  ),
                  const SizedBox(height: 20),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFAB1FCA), Color(0xFFF87572)],
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const EditProfileScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.edit_outlined,
                                color: Colors.white,
                              ),
                              label: const Text(
                                'Edit Profile',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFAB1FCA), Color(0xFFF87572)],
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: ElevatedButton.icon(
                              onPressed: () {
                                shareProfile(displayName);
                              },
                              icon: const Icon(
                                Icons.share_outlined,
                                color: Colors.white,
                              ),
                              label: const Text(
                                'Share Profile',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  StreamBuilder<QuerySnapshot<_Json>>(
                    stream: _postsStream,
                    builder: (context, postsSnap) {
                      if (postsSnap.hasError) {
                        debugPrint('POSTS STREAM ERROR: ${postsSnap.error}');
                      }
                      final docs = postsSnap.data?.docs ?? [];
                      final sortedDocs = [...docs]
                        ..sort((a, b) {
                          final tsA = a.data()['createdAt'];
                          final tsB = b.data()['createdAt'];
                          final dtA = tsA is Timestamp
                              ? tsA.toDate()
                              : DateTime.fromMillisecondsSinceEpoch(0);
                          final dtB = tsB is Timestamp
                              ? tsB.toDate()
                              : DateTime.fromMillisecondsSinceEpoch(0);
                          return dtB.compareTo(dtA);
                        });

                      final photoUrls = sortedDocs
                          .map(
                            (doc) => (doc.data()['imageUrl'] as String?) ?? '',
                          )
                          .where((url) => url.isNotEmpty)
                          .toList();

                      final latestPost = sortedDocs.isNotEmpty
                          ? sortedDocs.first.data()
                          : null;
                      final latestImageUrl =
                          (latestPost?['imageUrl'] as String?) ?? coverUrl;
                      final latestCaption =
                          (latestPost?['caption'] as String?) ?? '';
                      final latestTs = latestPost?['createdAt'];
                      final latestDateStr = _formatDateId(
                        latestTs is Timestamp ? latestTs.toDate() : null,
                      );

                      return Column(
                        children: [
                          ProfilePhotoGrid(
                            imageUrls: photoUrls,
                            cardColor: cardColor,
                            placeholderColor: placeholderColor,
                            onUploadTap: () =>
                                _handleUploadNewPhoto(currentUser.uid),
                          ),
                          const SizedBox(height: 12),
                          ProfileLatestPostCard(
                            displayName: displayName,
                            dateText: latestDateStr,
                            avatarUrl: photoUrl,
                            imageUrl: latestImageUrl,
                            caption: latestCaption,
                            cardColor: cardColor,
                            placeholderColor: placeholderColor,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
