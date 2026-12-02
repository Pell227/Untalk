
import 'package:cloud_firestore/cloud_firestore.dart';

class PostModel {
  final String id;
  final String userId;
  final String userName;
  final String? avatarUrl;
  final String content;

  // Foto lokal dan foto Base64
  final String? imagePath;
  final String? imageBase64;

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
    this.imageBase64,
    required this.createdAt,
    this.likeCount = 0,
    this.isLiked = false,
    this.isSaved = false,
  });

  // Mengubah data Firestore menjadi PostModel
  factory PostModel.fromMap(
    String id,
    Map<String, dynamic> map, {
    bool isLiked = false,
    bool isSaved = false,
  }) {
    final timestamp = map['createdAt'];

    return PostModel(
      id: id,
      userId: map['userId'] as String? ?? '',
      userName: map['userName'] as String? ?? 'Pengguna',
      avatarUrl: map['avatarUrl'] as String?,
      content: map['content'] as String? ?? '',
      imageBase64: map['imageBase64'] as String?,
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
      'imageBase64': imageBase64,
      'createdAt': Timestamp.fromDate(createdAt),
      'likeCount': likeCount,
    };
  }

  // Membuat salinan dengan nilai yang diperbarui
  PostModel copyWith({
    bool? isLiked,
    bool? isSaved,
    int? likeCount,
    String? imageBase64,
  }) {
    return PostModel(
      id: id,
      userId: userId,
      userName: userName,
      avatarUrl: avatarUrl,
      content: content,
      imagePath: imagePath,
      imageBase64: imageBase64 ?? this.imageBase64,
      createdAt: createdAt,
      likeCount: likeCount ?? this.likeCount,
      isLiked: isLiked ?? this.isLiked,
      isSaved: isSaved ?? this.isSaved,
    );
  }
}
