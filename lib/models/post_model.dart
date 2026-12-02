import 'package:cloud_firestore/cloud_firestore.dart';

class PostModel {
  final String id;
  final String userId;
  final String userName;
  final String? avatarUrl;
  final String content;
  final String? imagePath;
  final List<Map<String, String>> media;
  final List<String> imageUrls;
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
    List<Map<String, String>>? media,
    List<String>? imageUrls,
    List<String>? imagesBase64,
    String? imageBase64,
    required this.createdAt,
    this.likeCount = 0,
    this.isLiked = false,
    this.isSaved = false,
  })  : media = media ??
            (imageUrls ?? [])
                .map(
                  (url) => {
                    'url': url,
                    'type': 'image',
                  },
                )
                .toList(),
        imageUrls = imageUrls ??
            (media ?? [])
                .where((item) => item['type'] == 'image')
                .map((item) => item['url'] ?? '')
                .where((url) => url.isNotEmpty)
                .toList(),
        imagesBase64 = imagesBase64 ??
            (imageBase64 != null && imageBase64.isNotEmpty
                ? [imageBase64]
                : []);

  factory PostModel.fromMap(
    String id,
    Map<String, dynamic> map, {
    bool isLiked = false,
    bool isSaved = false,
  }) {
    final timestamp = map['createdAt'];

    List<Map<String, String>> mediaItems = [];

    if (map['media'] is List) {
      mediaItems = (map['media'] as List)
          .whereType<Map>()
          .map((item) {
            final url = item['url']?.toString() ?? '';
            final type = item['type']?.toString() ?? 'image';

            return {
              'url': url,
              'type': type,
            };
          })
          .where((item) => item['url']!.isNotEmpty)
          .toList();
    }

    if (mediaItems.isEmpty && map['imageUrls'] is List) {
      mediaItems = (map['imageUrls'] as List)
          .whereType<String>()
          .where((url) => url.isNotEmpty)
          .map(
            (url) => {
              'url': url,
              'type': 'image',
            },
          )
          .toList();
    }

    if (mediaItems.isEmpty &&
        map['imageUrl'] is String &&
        (map['imageUrl'] as String).isNotEmpty) {
      mediaItems = [
        {
          'url': map['imageUrl'] as String,
          'type': 'image',
        },
      ];
    }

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
      media: mediaItems,
      imageUrls: mediaItems
          .where((item) => item['type'] == 'image')
          .map((item) => item['url']!)
          .toList(),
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

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'avatarUrl': avatarUrl,
      'content': content,
      'media': media,
      'imageUrls': imageUrls,
      'imagesBase64': imagesBase64,
      'createdAt': Timestamp.fromDate(createdAt),
      'likeCount': likeCount,
    };
  }

  PostModel copyWith({
    String? content,
    bool? isLiked,
    bool? isSaved,
    int? likeCount,
    List<Map<String, String>>? media,
    List<String>? imageUrls,
    List<String>? imagesBase64,
  }) {
    return PostModel(
      id: id,
      userId: userId,
      userName: userName,
      avatarUrl: avatarUrl,
      content: content ?? this.content,
      imagePath: imagePath,
      media: media ?? this.media,
      imageUrls: imageUrls ?? (media != null ? null : this.imageUrls),
      imagesBase64: imagesBase64 ?? this.imagesBase64,
      createdAt: createdAt,
      likeCount: likeCount ?? this.likeCount,
      isLiked: isLiked ?? this.isLiked,
      isSaved: isSaved ?? this.isSaved,
    );
  }
}
