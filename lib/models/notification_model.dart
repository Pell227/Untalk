import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  like,
  comment,
  reply,
  mention,
  share,
  follow,
  friendRequest,
  friendAccepted,
  tag,
  system,
}

enum FriendRequestStatus { pending, accepted, declined }

class NotificationModel {
  final String id;
  final NotificationType type;

  final String? actorId;
  final String actorName;
  final String? actorAvatarUrl;

  final String? postId;
  final String? commentId;

  final String? preview;
  final DateTime createdAt;
  final bool isRead;

  final FriendRequestStatus requestStatus;

  const NotificationModel({
    required this.id,
    required this.type,
    this.actorId,
    required this.actorName,
    this.actorAvatarUrl,
    this.postId,
    this.commentId,
    this.preview,
    required this.createdAt,
    this.isRead = false,
    this.requestStatus = FriendRequestStatus.pending,
  });

  factory NotificationModel.fromMap(String id, Map<String, dynamic> map) {
    final timestamp = map['createdAt'];

  final DateTime createdAt;
    if (timestamp is Timestamp) {
      createdAt = timestamp.toDate();
    } else if (timestamp is DateTime) {
      createdAt = timestamp;
    } else {
      createdAt = DateTime.now();
    }

    final actorName = map['actorName'] as String?;

    return NotificationModel(
      id: id,
      type:
          NotificationType.values.asNameMap()[map['type']] ??
          NotificationType.system,
      actorId: map['actorId'] as String?,
      actorName: actorName != null && actorName.trim().isNotEmpty
          ? actorName
          : 'Someone',
      actorAvatarUrl: map['actorAvatarUrl'] as String?,
      postId: map['postId'] as String?,
      commentId: map['commentId'] as String?,
      preview: map['preview'] as String?,
      createdAt: createdAt,
      isRead: map['isRead'] == true,
      requestStatus:
          FriendRequestStatus.values.asNameMap()[map['requestStatus']] ??
          FriendRequestStatus.pending,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type.name,
      if (actorId != null) 'actorId': actorId,
      'actorName': actorName,
      if (actorAvatarUrl != null) 'actorAvatarUrl': actorAvatarUrl,
      if (postId != null) 'postId': postId,
      if (commentId != null) 'commentId': commentId,
      if (preview != null) 'preview': preview,
      'createdAt': Timestamp.fromDate(createdAt),
      'isRead': isRead,
      'requestStatus': requestStatus.name,
    };
  }

  NotificationModel copyWith({
    String? id,
    NotificationType? type,
    String? actorId,
    String? actorName,
    String? actorAvatarUrl,
    String? postId,
    String? commentId,
    String? preview,
    DateTime? createdAt,
    bool? isRead,
    FriendRequestStatus? requestStatus,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      type: type ?? this.type,
      actorId: actorId ?? this.actorId,
      actorName: actorName ?? this.actorName,
      actorAvatarUrl: actorAvatarUrl ?? this.actorAvatarUrl,
      postId: postId ?? this.postId,
      commentId: commentId ?? this.commentId,
      preview: preview ?? this.preview,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      requestStatus: requestStatus ?? this.requestStatus,
    );
  }
}
