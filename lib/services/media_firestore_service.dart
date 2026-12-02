import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'supabase_storage_service.dart';

typedef _Media = Map<String, String>;

class MediaFirestoreService {
  final SupabaseStorageService _storageService;
  final FirebaseFirestore _firestore;

  MediaFirestoreService({
    SupabaseStorageService? storageService,
    FirebaseFirestore? firestore,
  }) : _storageService = storageService ?? SupabaseStorageService(),
       _firestore = firestore ?? FirebaseFirestore.instance;

  Future<String> updateUserPhotoUrl({
    required File imageFile,
    required String uid,
  }) async {
    final publicUrl = await _storageService.uploadImage(
      file: imageFile,
      folder: 'avatars/$uid',
    );

    await _firestore.collection('users').doc(uid).set({
      'photoUrl': publicUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return publicUrl;
  }

  Future<String> updateUserCoverUrl({
    required File imageFile,
    required String uid,
  }) async {
    final publicUrl = await _storageService.uploadImage(
      file: imageFile,
      folder: 'covers/$uid',
    );

    await _firestore.collection('users').doc(uid).set({
      'coverUrl': publicUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return publicUrl;
  }

  Future<List<_Media>> uploadPostMedia({
    required List<String> mediaPaths,
    required String authorId,
  }) async {
    final List<_Media> uploadedMedia = [];

    for (final mediaPath in mediaPaths) {
      final file = File(mediaPath);

      if (!await file.exists()) {
        throw Exception('File tidak ditemukan: $mediaPath');
      }

      final extension = mediaPath.split('.').last.toLowerCase();

      final isVideo = [
        'mp4',
        'mov',
        'm4v',
        'webm',
        '3gp',
        'avi',
      ].contains(extension);

      final isImage = [
        'jpg',
        'jpeg',
        'png',
        'webp',
        'gif',
        'heic',
        'heif',
      ].contains(extension);

      if (!isImage && !isVideo) {
        throw Exception('Format media tidak didukung: $extension');
      }

      final publicUrl = await _storageService.uploadMedia(
        file: file,
        folder: 'posts/$authorId',
      );

      uploadedMedia.add({
        'url': publicUrl,
        'type': isVideo ? 'video' : 'image',
      });
    }

    return uploadedMedia;
  }

  Future<List<String>> uploadPostImages({
    required List<String> imagePaths,
    required String authorId,
  }) async {
    final uploadedMedia = await uploadPostMedia(
      mediaPaths: imagePaths,
      authorId: authorId,
    );

    return uploadedMedia
        .where((media) => media['type'] == 'image')
        .map((media) => media['url']!)
        .toList();
  }

  Future<String> createPostImage({
    required File imageFile,
    required String authorId,
    String caption = '',
  }) async {
    final publicUrl = await _storageService.uploadImage(
      file: imageFile,
      folder: 'posts/$authorId',
    );

    await _firestore.collection('posts').add({
      'authorId': authorId,
      'imageUrl': publicUrl,
      'imageUrls': [publicUrl],
      'caption': caption,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return publicUrl;
  }
}
