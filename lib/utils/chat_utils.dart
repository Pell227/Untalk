import 'package:flutter/foundation.dart';

import '../models/chat_model.dart';

/// Single source of truth for the chat list.
///
/// Both the chat list screen and the bird in the nav bar read this, so the
/// unread count on the bird always matches the list. Same idea as
/// `themeNotifier` in theme_controller.dart.
///
/// TODO: when Firestore is connected, fill this from the chats stream and
/// delete [sampleChats] and [simulateIncomingMessage].
final ValueNotifier<List<ChatModel>> chatsNotifier =
    ValueNotifier<List<ChatModel>>(sampleChats());

/// Total unread messages the user should be told about.
/// Muted chats are ignored: no badge and no chirp for them.
int unreadMessageCount(List<ChatModel> chats) {
  var total = 0;
  for (final chat in chats) {
    if (!chat.isMuted) total += chat.unreadCount;
  }
  return total;
}

int _simulationStep = 0;

/// Fakes a new incoming message so the bird's chirp can be tested without a
/// backend. The bird calls this on long-press for now.
void simulateIncomingMessage() {
  final chats = List<ChatModel>.of(chatsNotifier.value);
  final candidates = [
    for (var i = 0; i < chats.length; i++)
      if (!chats[i].isMuted) i,
  ];
  if (candidates.isEmpty) return;

  final i = candidates[_simulationStep++ % candidates.length];
  final chat = chats[i];
  chats[i] = chat.copyWith(
    unreadCount: chat.unreadCount + 1,
    lastMessage: 'Hey, are you there? 👋',
    lastMessageAt: DateTime.now(),
    lastMessageIsMine: false,
  );
  chatsNotifier.value = chats;
}

List<ChatModel> sampleChats() {
  final now = DateTime.now();
  return [
    ChatModel(
      id: 'c1',
      name: 'Felisia',
      lastMessage: 'Are you coming to the meeting later?',
      lastMessageAt: now.subtract(const Duration(minutes: 3)),
      unreadCount: 2,
      isOnline: true,
      isPinned: true,
    ),
    ChatModel(
      id: 'c2',
      name: 'Yael',
      lastMessage: 'Sent you the slides',
      lastMessageAt: now.subtract(const Duration(minutes: 40)),
      lastMessageIsMine: true,
      lastMessageIsRead: true,
      isOnline: true,
    ),
    ChatModel(
      id: 'c3',
      name: 'Mobprog Group',
      lastMessage: 'William: deadline is on Friday',
      lastMessageAt: now.subtract(const Duration(hours: 3)),
      unreadCount: 14,
      isMuted: true,
      isGroup: true,
    ),
    ChatModel(
      id: 'c4',
      name: 'Azzarqy',
      lastMessage: 'Okay, see you tomorrow!',
      lastMessageAt: now.subtract(const Duration(days: 1, hours: 2)),
      lastMessageIsMine: true,
      lastMessageIsRead: false,
    ),
    ChatModel(
      id: 'c5',
      name: 'Budi',
      lastMessage: 'Thanks bro 🙏',
      lastMessageAt: now.subtract(const Duration(days: 3)),
    ),
    ChatModel(
      id: 'c6',
      name: 'Sinta',
      lastMessage: 'Can you send me the photo from last week?',
      lastMessageAt: now.subtract(const Duration(days: 12)),
      unreadCount: 1,
    ),
  ];
}