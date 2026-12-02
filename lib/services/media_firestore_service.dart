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
      'caption': caption,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return publicUrl;
  }
}
