import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'supabase_storage_service.dart';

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

  Future<List<String>> uploadPostImages({
    required List<String> imagePaths,
    required String authorId,
  }) async {
    final List<String> imageUrls = [];

    for (int i = 0; i < imagePaths.length; i++) {
      final imageFile = File(imagePaths[i]);

      if (!await imageFile.exists()) {
        throw Exception('Foto tidak ditemukan: ${imagePaths[i]}');
      }

      final publicUrl = await _storageService.uploadImage(
        file: imageFile,
        folder: 'posts/$authorId',
      );

      imageUrls.add(publicUrl);
    }

    return imageUrls;
  }

  // ==========================================
  // MEMBUAT POSTINGAN DENGAN SATU FOTO
  // (UNTUK KOMPATIBILITAS KODE LAMA)
  // ==========================================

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
