import 'package:flutter/material.dart';

import '../models/chat_model.dart';

class ChatListTile extends StatelessWidget {
  final ChatModel chat;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const ChatListTile({
    super.key,
    required this.chat,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final unread = chat.hasUnread;

    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              _Avatar(chat: chat),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            chat.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight:
                                  unread ? FontWeight.w700 : FontWeight.w600,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        if (chat.isPinned) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.push_pin_rounded,
                            size: 14,
                            color: Colors.black45,
                          ),
                        ],
                        if (chat.isMuted) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.notifications_off_rounded,
                            size: 14,
                            color: Colors.black45,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            chat.lastMessageIsMine
                                ? 'You: ${chat.lastMessage}'
                                : chat.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  unread ? FontWeight.w600 : FontWeight.w400,
                              color: unread ? Colors.black87 : Colors.black54,
                            ),
                          ),
                        ),
                        Text(
                          ' · ${_formatTime(chat.lastMessageAt)}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildTrailing(primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrailing(Color primary) {
    if (chat.hasUnread) {
      final text = chat.unreadCount > 99 ? '99+' : '${chat.unreadCount}';
      return Container(
        constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: chat.isMuted ? Colors.black38 : primary,
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    if (chat.lastMessageIsMine) {
      return Icon(
        chat.lastMessageIsRead ? Icons.done_all_rounded : Icons.done_rounded,
        size: 18,
        color: chat.lastMessageIsRead ? primary : Colors.black38,
      );
    }

    return const SizedBox.shrink();
  }
}

class _Avatar extends StatelessWidget {
  final ChatModel chat;
  const _Avatar({required this.chat});

  @override
  Widget build(BuildContext context) {
    final hasAvatar = chat.avatarUrl != null && chat.avatarUrl!.isNotEmpty;

    Widget? child;
    if (!hasAvatar) {
      child = chat.isGroup
          ? const Icon(Icons.groups_rounded, color: Colors.white, size: 28)
          : Text(
              chat.name.isNotEmpty ? chat.name[0].toUpperCase() : 'U',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            );
    }

    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: const Color(0xFF1877F2),
            backgroundImage: hasAvatar ? NetworkImage(chat.avatarUrl!) : null,
            child: child,
          ),
          if (chat.isOnline)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: const Color(0xFF31A24C),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _formatTime(DateTime t) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  final diffDays = today.difference(day).inDays;

  if (diffDays <= 0) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
  if (diffDays == 1) return 'Yesterday';
  if (diffDays < 7) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[t.weekday - 1];
  }
  return '${t.day}/${t.month}/${t.year % 100}';
}