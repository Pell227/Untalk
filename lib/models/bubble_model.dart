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