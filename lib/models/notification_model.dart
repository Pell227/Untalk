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

  /// Name of the person who triggered the notification.
  final String actorName;
  final String? actorAvatarUrl;

  /// Optional snippet, e.g. the comment text or the post content.
  final String? preview;
  final DateTime createdAt;
  final bool isRead;

  /// Only used when [type] is [NotificationType.friendRequest].
  final FriendRequestStatus requestStatus;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.actorName,
    this.actorAvatarUrl,
    this.preview,
    required this.createdAt,
    this.isRead = false,
    this.requestStatus = FriendRequestStatus.pending,
  });

  NotificationModel copyWith({
    String? id,
    NotificationType? type,
    String? actorName,
    String? actorAvatarUrl,
    String? preview,
    DateTime? createdAt,
    bool? isRead,
    FriendRequestStatus? requestStatus,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      type: type ?? this.type,
      actorName: actorName ?? this.actorName,
      actorAvatarUrl: actorAvatarUrl ?? this.actorAvatarUrl,
      preview: preview ?? this.preview,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      requestStatus: requestStatus ?? this.requestStatus,
    );
  }
}