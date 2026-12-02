import 'package:flutter/foundation.dart';

import '../models/chat_model.dart';
import '../models/bubble_model.dart';
import 'chat_utils.dart';

String? activeChatId;

final Map<String, ValueNotifier<List<MessageModel>>> _conversations = {};
int _idCounter = 0;
int _replyCounter = 0;

String _newId() => 'm${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

ValueNotifier<List<MessageModel>> conversationOf(ChatModel chat) {
  return _conversations.putIfAbsent(
    chat.id,
    () => ValueNotifier<List<MessageModel>>(_sampleConversation(chat)),
  );
}

Future<void> sendMessage(
  ChatModel chat,
  String text, {
  ValueChanged<bool>? onTyping,
}) async {
  final conversation = conversationOf(chat);

  final message = MessageModel(
    id: _newId(),
    text: text,
    isMine: true,
    sentAt: DateTime.now(),
    status: MessageStatus.sent,
  );
  conversation.value = [...conversation.value, message];
  _updateChatPreview(chat.id, text, mine: true);

  await Future<void>.delayed(const Duration(milliseconds: 600));
  conversation.value = [
    for (final m in conversation.value)
      m.id == message.id ? m.copyWith(status: MessageStatus.delivered) : m,
  ];

  await Future<void>.delayed(const Duration(milliseconds: 900));
  onTyping?.call(true);
  await Future<void>.delayed(const Duration(milliseconds: 1500));
  onTyping?.call(false);

  const replies = [
    'Okay 👍',
    'Haha nice',
    'Got it!',
    'Sounds good to me',
    'Wait, really?',
    'Let me check and get back to you',
  ];
  final replyText = replies[_replyCounter++ % replies.length];
  final seen = activeChatId == chat.id;

  conversation.value = [
    for (final m in conversation.value)
      (seen && m.isMine) ? m.copyWith(status: MessageStatus.read) : m,
    MessageModel(
      id: _newId(),
      text: replyText,
      isMine: false,
      sentAt: DateTime.now(),
      senderName: chat.isGroup ? 'William' : null,
    ),
  ];
  _updateChatPreview(chat.id, replyText, mine: false);
}

void _updateChatPreview(String chatId, String text, {required bool mine}) {
  chatsNotifier.value = [
    for (final c in chatsNotifier.value)
      if (c.id == chatId)
        c.copyWith(
          lastMessage: text,
          lastMessageAt: DateTime.now(),
          lastMessageIsMine: mine,
          lastMessageIsRead: false,
          unreadCount: mine
              ? 0
              : (activeChatId == chatId ? 0 : c.unreadCount + 1),
        )
      else
        c,
  ];
}

List<MessageModel> _sampleConversation(ChatModel chat) {
  final script = <(String, bool)>[
    ('Hey! 👋', false),
    ('Hi, how are you?', true),
    ('Doing good, just busy with the project', false),
    ('Same here haha', true),
    ('Did you finish the mobprog assignment?', false),
    ('Almost, still working on the chat screen', true),
    (chat.lastMessage, chat.lastMessageIsMine),
  ];
  const groupSenders = ['William', 'Felisia', 'Yael'];
  final count = script.length;

  final messages = <MessageModel>[];
  for (var i = 0; i < count; i++) {
    var text = script[i].$1;
    final mine = script[i].$2;
    String? sender =
        (chat.isGroup && !mine) ? groupSenders[i % groupSenders.length] : null;

    if (chat.isGroup && !mine && i == count - 1) {
      final cut = text.indexOf(': ');
      if (cut > 0) {
        sender = text.substring(0, cut);
        text = text.substring(cut + 2);
      }
    }

    final minutesBack = (count - 1 - i) * 6 + (i < 3 ? 24 * 60 : 0);

    messages.add(
      MessageModel(
        id: '${chat.id}_$i',
        text: text,
        isMine: mine,
        sentAt: chat.lastMessageAt.subtract(Duration(minutes: minutesBack)),
        senderName: sender,
        status: mine
            ? ((i == count - 1 && !chat.lastMessageIsRead)
                ? MessageStatus.delivered
                : MessageStatus.read)
            : MessageStatus.read,
      ),
    );
  }
  return messages;
}