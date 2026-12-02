import 'package:flutter/foundation.dart';

import '../models/chat_model.dart';

final ValueNotifier<List<ChatModel>> chatsNotifier =
    ValueNotifier<List<ChatModel>>(const <ChatModel>[]);

final ValueNotifier<Object?> chatsErrorNotifier = ValueNotifier<Object?>(null);

int unreadMessageCount(List<ChatModel> chats) {
  var total = 0;
  for (final chat in chats) {
    if (!chat.isMuted) total += chat.unreadCount;
  }
  return total;
}

