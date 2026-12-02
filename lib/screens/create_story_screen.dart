
import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/media_picker_service.dart';
import '../utils/theme_controller.dart';

class CreateStoryScreen extends StatefulWidget {
  const CreateStoryScreen({super.key});

  @override
  State<CreateStoryScreen> createState() => _CreateStoryScreenState();
}

class _CreateStoryScreenState extends State<CreateStoryScreen> {
  File? _selectedFile;
  String? _mediaType;
  bool _isUploading = false;
  bool _isPickingMedia = false;

  Future<void> _pickMedia() async {
    if (_isPickingMedia || _isUploading) return;

    setState(() {
      _isPickingMedia = true;
    });

    try {
      final pickedFiles = await MediaPickerService.pickMedia(
        context,
        allowMultiple: false,
      );

      if (pickedFiles.isEmpty || !mounted) return;

      final pickedFile = pickedFiles.first;
      final extension = pickedFile.path.split('.').last.toLowerCase();

      final isVideo = [
        'mp4',
        'mov',
        'avi',
        'mkv',
        'webm',
        'm4v',
        '3gp',
      ].contains(extension);

      setState(() {
        _selectedFile = File(pickedFile.path);
        _mediaType = isVideo ? 'video' : 'image';
      });
    } catch (e) {
      _showMessage('Gagal memilih media: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isPickingMedia = false;
        });
      }
    }
  }

  String _getContentType(String extension) {
    switch (extension.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'avi':
        return 'video/x-msvideo';
      case 'mkv':
        return 'video/x-matroska';
      case 'webm':
        return 'video/webm';
      case 'm4v':
        return 'video/x-m4v';
      case '3gp':
        return 'video/3gpp';
      default:
        return 'application/octet-stream';
    }
  }

  Future<void> _uploadStory() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    if (_selectedFile == null || _mediaType == null) {
      _showMessage('Pilih foto atau video terlebih dahulu.');
      return;
    }

    setState(() {
      _isUploading = true;
    });

    String? storagePath;

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final userData = userDoc.data() ?? {};

      final username = userData['username'] ??
          userData['name'] ??
          user.displayName ??
          'Pengguna';

      final avatarUrl = userData['photoUrl'] ??
          userData['avatarUrl'] ??
          user.photoURL ??
          '';

      final extension =
          _selectedFile!.path.split('.').last.toLowerCase();

      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}.$extension';

      storagePath = 'stories/${user.uid}/$fileName';

      final storage = Supabase.instance.client.storage.from('untalk');

      await storage.upload(
        storagePath,
        _selectedFile!,
        fileOptions: FileOptions(
          contentType: _getContentType(extension),
          upsert: false,
        ),
      );

      final mediaUrl = storage.getPublicUrl(storagePath);
      final now = Timestamp.now();

      await FirebaseFirestore.instance.collection('stories').add({
        'userId': user.uid,
        'username': username,
        'avatarUrl': avatarUrl,
        'mediaUrl': mediaUrl,
        'storagePath': storagePath,
        'type': _mediaType,
        'createdAt': now,
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(hours: 24)),
        ),
        'reactions': [],
        'viewedBy': [],
      });

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (storagePath != null) {
        try {
          await Supabase.instance.client.storage
              .from('untalk')
              .remove([storagePath]);
        } catch (_) {}
      }

      _showMessage('Gagal membagikan Story: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, child) {
        final isDark = mode == ThemeMode.dark;
        final backgroundColor =
            isDark ? const Color(0xFF121212) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;
        final secondaryColor =
            isDark ? Colors.white70 : Colors.black54;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            foregroundColor: textColor,
            elevation: 0,
            title: const Text('Buat Story'),
            actions: [
              TextButton(
                onPressed: _isUploading ||
                        _isPickingMedia ||
                        _selectedFile == null
                    ? null
                    : _uploadStory,
                child: _isUploading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Bagikan',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GestureDetector(
                  onTap: _isUploading || _isPickingMedia
                      ? null
                      : _pickMedia,
                  child: Container(
                    height: 420,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF242424)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _selectedFile == null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_isPickingMedia)
                                const CircularProgressIndicator()
                              else
                                Icon(
                                  Icons.add_photo_alternate_outlined,
                                  size: 58,
                                  color: secondaryColor,
                                ),
                              const SizedBox(height: 12),
                              Text(
                                _isPickingMedia
                                    ? 'Memilih media...'
                                    : 'Pilih foto atau video',
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Ketuk untuk memilih media',
                                style: TextStyle(
                                  color: secondaryColor,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          )
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              if (_mediaType == 'image')
                                Image.file(
                                  _selectedFile!,
                                  fit: BoxFit.contain,
                                )
                              else
                                Container(
                                  color: Colors.black,
                                  child: const Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.play_circle_fill,
                                        color: Colors.white,
                                        size: 76,
                                      ),
                                      SizedBox(height: 12),
                                      Text(
                                        'Video dipilih',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              Positioned(
                                top: 12,
                                right: 12,
                                child: IconButton(
                                  onPressed: _isUploading
                                      ? null
                                      : () {
                                          setState(() {
                                            _selectedFile = null;
                                            _mediaType = null;
                                          });
                                        },
                                  style: IconButton.styleFrom(
                                    backgroundColor: Colors.black54,
                                  ),
                                  icon: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 12,
                                right: 12,
                                child: IconButton(
                                  onPressed: _isUploading || _isPickingMedia
                                      ? null
                                      : _pickMedia,
                                  style: IconButton.styleFrom(
                                    backgroundColor: Colors.black54,
                                  ),
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Story akan otomatis terhapus setelah 24 jam.',
                  style: TextStyle(
                    color: secondaryColor,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isUploading ||
                            _isPickingMedia ||
                            _selectedFile == null
                        ? null
                        : _uploadStory,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isUploading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : const Text(
                            'Bagikan Story',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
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
