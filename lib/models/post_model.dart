import 'package:cloud_firestore/cloud_firestore.dart';

class PostModel {
  final String id;
  final String userId;
  final String userName;
  final String? avatarUrl;
  final String content;

  // Foto lokal
  final String? imagePath;

  // Foto baru dari Supabase Storage
  final List<String> imageUrls;

  // Foto lama yang masih menggunakan Base64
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
    List<String>? imageUrls,
    List<String>? imagesBase64,
    String? imageBase64,
    required this.createdAt,
    this.likeCount = 0,
    this.isLiked = false,
    this.isSaved = false,
  })  : imageUrls = imageUrls ?? [],
        imagesBase64 = imagesBase64 ??
            (imageBase64 != null && imageBase64.isNotEmpty
                ? [imageBase64]
                : []);

  // ==========================================
  // FIRESTORE -> POST MODEL
  // ==========================================

  factory PostModel.fromMap(
    String id,
    Map<String, dynamic> map, {
    bool isLiked = false,
    bool isSaved = false,
  }) {
    final timestamp = map['createdAt'];

    // Mengambil URL foto dari Supabase
    List<String> urls = [];

    if (map['imageUrls'] is List) {
      urls = (map['imageUrls'] as List)
          .whereType<String>()
          .where((url) => url.isNotEmpty)
          .toList();
    } else if (map['imageUrl'] is String &&
        (map['imageUrl'] as String).isNotEmpty) {
      // Mendukung format satu foto
      urls = [map['imageUrl'] as String];
    }

    // Mengambil foto Base64 dari postingan lama
    List<String> base64Images = [];

    if (map['imagesBase64'] is List) {
      base64Images = (map['imagesBase64'] as List)
          .whereType<String>()
          .where((image) => image.isNotEmpty)
          .toList();
    } else if (map['imageBase64'] is String &&
        (map['imageBase64'] as String).isNotEmpty) {
      base64Images = [map['imageBase64'] as String];
    }

    return PostModel(
      id: id,
      userId: map['userId'] as String? ??
          map['authorId'] as String? ??
          '',
      userName: map['userName'] as String? ?? 'Pengguna',
      avatarUrl: map['avatarUrl'] as String?,
      content: map['content'] as String? ??
          map['caption'] as String? ??
          '',
      imageUrls: urls,
      imagesBase64: base64Images,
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

  // ==========================================
  // POST MODEL -> FIRESTORE
  // ==========================================

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'avatarUrl': avatarUrl,
      'content': content,
      'imageUrls': imageUrls,
      'imagesBase64': imagesBase64,
      'createdAt': Timestamp.fromDate(createdAt),
      'likeCount': likeCount,
    };
  }

  // ==========================================
  // COPY WITH
  // ==========================================

  PostModel copyWith({
    bool? isLiked,
    bool? isSaved,
    int? likeCount,
    List<String>? imageUrls,
    List<String>? imagesBase64,
  }) {
    return PostModel(
      id: id,
      userId: userId,
      userName: userName,
      avatarUrl: avatarUrl,
      content: content,
      imagePath: imagePath,
      imageUrls: imageUrls ?? this.imageUrls,
      imagesBase64: imagesBase64 ?? this.imagesBase64,
      createdAt: createdAt,
      likeCount: likeCount ?? this.likeCount,
      isLiked: isLiked ?? this.isLiked,
      isSaved: isSaved ?? this.isSaved,
    );
  }
}
