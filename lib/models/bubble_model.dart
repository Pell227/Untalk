import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageStatus { sending, sent, delivered, read }

class MessageModel {
  final String id;
  final String text;

  final bool isMine;
  final DateTime sentAt;

  final MessageStatus status;

  final String? senderName;

  const MessageModel({
    required this.id,
    required this.text,
    required this.isMine,
    required this.sentAt,
    this.status = MessageStatus.sent,
    this.senderName,
  });

  factory MessageModel.fromMap(
    String id,
    Map<String, dynamic> map, {
    required String currentUid,
    bool isPending = false,
  }) {
    final sentAt = map['sentAt'];

    return MessageModel(
      id: id,
      text: map['text'] as String? ?? '',
      isMine: map['senderId'] == currentUid,
      sentAt: sentAt is Timestamp ? sentAt.toDate() : DateTime.now(),
      status: isPending ? MessageStatus.sending : MessageStatus.sent,
    );
  }

  MessageModel copyWith({MessageStatus? status}) {
    return MessageModel(
      id: id,
      text: text,
      isMine: isMine,
      sentAt: sentAt,
      status: status ?? this.status,
      senderName: senderName,
    );
  }
}
