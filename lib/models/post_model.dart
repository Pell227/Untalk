
import 'package:cloud_firestore/cloud_firestore.dart';

class PostModel {
  final String id;
  final String userId;
  final String userName;
  final String? avatarUrl;
  final String content;

  // Foto lokal dan daftar foto Base64
  final String? imagePath;
  final List<String> imagesBase64;

  final DateTime createdAt;
  final int likeCount;
  final bool isLiked;
  final bool isSaved;

  PostModel({
    required this.id,
    required this.userId,
    required this.userName,
    this.avatarUrl,
    required this.content,
    this.imagePath,
    List<String>? imagesBase64,
    String? imageBase64,
    required this.createdAt,
    this.likeCount = 0,
    this.isLiked = false,
    this.isSaved = false,
  }) : imagesBase64 = imagesBase64 ??
            (imageBase64 != null && imageBase64.isNotEmpty
                ? [imageBase64]
                : []);

  // Mengubah data Firestore menjadi PostModel
  factory PostModel.fromMap(
    String id,
    Map<String, dynamic> map, {
    bool isLiked = false,
    bool isSaved = false,
  }) {
    final timestamp = map['createdAt'];

    // Mendukung format baru dan format postingan lama
    List<String> images = [];

    if (map['imagesBase64'] is List) {
      images = (map['imagesBase64'] as List)
          .whereType<String>()
          .toList();
    } else if (map['imageBase64'] is String &&
        (map['imageBase64'] as String).isNotEmpty) {
      images = [map['imageBase64'] as String];
    }

    return PostModel(
      id: id,
      userId: map['userId'] as String? ?? '',
      userName: map['userName'] as String? ?? 'Pengguna',
      avatarUrl: map['avatarUrl'] as String?,
      content: map['content'] as String? ?? '',
      imagesBase64: images,
      createdAt: timestamp is Timestamp
          ? timestamp.toDate()
          : timestamp is DateTime
              ? timestamp
              : DateTime.now(),
      likeCount: (map['likeCount'] as num?)?.toInt() ?? 0,
      isLiked: isLiked,
      isSaved: isSaved,
    );
  }

  // Mengubah PostModel menjadi data Firestore
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'avatarUrl': avatarUrl,
      'content': content,
      'imagesBase64': imagesBase64,
      'createdAt': Timestamp.fromDate(createdAt),
      'likeCount': likeCount,
    };
  }

  // Membuat salinan dengan nilai yang diperbarui
  PostModel copyWith({
    bool? isLiked,
    bool? isSaved,
    int? likeCount,
    List<String>? imagesBase64,
  }) {
    return PostModel(
      id: id,
      userId: userId,
      userName: userName,
      avatarUrl: avatarUrl,
      content: content,
      imagePath: imagePath,
      imagesBase64: imagesBase64 ?? this.imagesBase64,
      createdAt: createdAt,
      likeCount: likeCount ?? this.likeCount,
      isLiked: isLiked ?? this.isLiked,
      isSaved: isSaved ?? this.isSaved,
    );
  }
}
