import 'package:cloud_firestore/cloud_firestore.dart';

class ChatModel {
  final String id;
  final String name;
  final String? avatarUrl;

  final String lastMessage;
  final DateTime lastMessageAt;

  final bool lastMessageIsMine;

  final bool lastMessageIsRead;

  final int unreadCount;
  final bool isOnline;
  final bool isMuted;
  final bool isPinned;
  final bool isGroup;

  final String? otherUserId;

  const ChatModel({
    required this.id,
    required this.name,
    this.avatarUrl,
    required this.lastMessage,
    required this.lastMessageAt,
    this.lastMessageIsMine = false,
    this.lastMessageIsRead = false,
    this.unreadCount = 0,
    this.isOnline = false,
    this.isMuted = false,
    this.isPinned = false,
    this.isGroup = false,
    this.otherUserId,
  });

  factory ChatModel.fromMap(
    String id,
    Map<String, dynamic> map, {
    required String currentUid,
  }) {
    final participants = _stringList(map['participants']);
    final otherId = participants.firstWhere(
      (uid) => uid != currentUid,
      orElse: () => '',
    );

    final other = _asMap(_asMap(map['members'])[otherId]);
    final unread = _asMap(map['unread']);

    final lastMessageAt = _toDate(map['lastMessageAt']);
    final otherReadAt = _toDate(_asMap(map['readAt'])[otherId]);
    final isMine = map['lastSenderId'] == currentUid;

    final name = other['name'];
    final photo = other['photoUrl'];

    return ChatModel(
      id: id,
      name: name is String && name.trim().isNotEmpty ? name : 'User',
      avatarUrl: photo is String && photo.isNotEmpty ? photo : null,
      lastMessage: map['lastMessage'] as String? ?? '',
      lastMessageAt: lastMessageAt ?? DateTime.now(),
      lastMessageIsMine: isMine,
      lastMessageIsRead: isMine &&
          lastMessageAt != null &&
          otherReadAt != null &&
          !otherReadAt.isBefore(lastMessageAt),
      unreadCount: (unread[currentUid] as num?)?.toInt() ?? 0,
      isMuted: _stringList(map['mutedBy']).contains(currentUid),
      isPinned: _stringList(map['pinnedBy']).contains(currentUid),
      otherUserId: otherId.isEmpty ? null : otherId,
    );
  }

  bool get hasUnread => unreadCount > 0;

  ChatModel copyWith({
    String? id,
    String? name,
    String? avatarUrl,
    String? lastMessage,
    DateTime? lastMessageAt,
    bool? lastMessageIsMine,
    bool? lastMessageIsRead,
    int? unreadCount,
    bool? isOnline,
    bool? isMuted,
    bool? isPinned,
    bool? isGroup,
    String? otherUserId,
  }) {
    return ChatModel(
      id: id ?? this.id,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      lastMessageIsMine: lastMessageIsMine ?? this.lastMessageIsMine,
      lastMessageIsRead: lastMessageIsRead ?? this.lastMessageIsRead,
      unreadCount: unreadCount ?? this.unreadCount,
      isOnline: isOnline ?? this.isOnline,
      isMuted: isMuted ?? this.isMuted,
      isPinned: isPinned ?? this.isPinned,
      isGroup: isGroup ?? this.isGroup,
      otherUserId: otherUserId ?? this.otherUserId,
    );
  }
}

Map<String, dynamic> _asMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<String> _stringList(Object? value) =>
    value is List ? value.whereType<String>().toList() : <String>[];

DateTime? _toDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
