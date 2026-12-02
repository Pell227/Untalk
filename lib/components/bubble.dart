import 'package:flutter/material.dart';

import '../models/bubble_model.dart';
import '../utils/app_colors.dart';

/// One message bubble. Follows the light/dark theme.
///
/// - My messages: right side, brand gradient, white text.
/// - Their messages: left side, grey bubble.
/// - Consecutive messages from the same sender are "grouped": the corners
///   touching the neighbours get flatter, and only the last bubble of a group
///   shows the [avatar].
class ChatBubble extends StatelessWidget {
  final MessageModel message;
  final bool isFirstInGroup;
  final bool isLastInGroup;

  /// Show the time (and sent/read ticks) under the bubble.
  final bool showMeta;

  /// Show the sender's name above the bubble (group chats).
  final bool showSenderName;

  /// Small avatar (about 28px) shown next to the last bubble of a group of
  /// received messages.
  final Widget? avatar;

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const ChatBubble({
    super.key,
    required this.message,
    this.isFirstInGroup = true,
    this.isLastInGroup = true,
    this.showMeta = false,
    this.showSenderName = false,
    this.avatar,
    this.onTap,
    this.onLongPress,
  });

  static const double _avatarSlot = 28;
  static const double _avatarGap = 6;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final mine = message.isMine;
    final maxWidth = MediaQuery.sizeOf(context).width * 0.72;

    const big = Radius.circular(20);
    const small = Radius.circular(5);

    final radius = mine
        ? BorderRadius.only(
            topLeft: big,
            bottomLeft: big,
            topRight: isFirstInGroup ? big : small,
            bottomRight: isLastInGroup ? big : small,
          )
        : BorderRadius.only(
            topRight: big,
            bottomRight: big,
            topLeft: isFirstInGroup ? big : small,
            bottomLeft: isLastInGroup ? big : small,
          );

    final bubble = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        gradient: mine ? AppColors.gradient : null,
        color: mine
            ? null
            : (isDark ? const Color(0xFF2F3033) : const Color(0xFFE9EBEE)),
        borderRadius: radius,
      ),
      child: Text(
        message.text,
        style: TextStyle(
          fontSize: 15.5,
          height: 1.3,
          color: mine ? Colors.white : cs.onSurface,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showSenderName && message.senderName != null)
          Padding(
            padding: const EdgeInsets.only(
              left: _avatarSlot + _avatarGap + 12,
              bottom: 3,
            ),
            child: Text(
              message.senderName!,
              style: TextStyle(
                fontSize: 12,
                color: cs.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!mine) ...[
              SizedBox(
                width: _avatarSlot,
                height: _avatarSlot,
                child: isLastInGroup ? avatar : null,
              ),
              const SizedBox(width: _avatarGap),
            ],
            Flexible(
              child: GestureDetector(
                onTap: onTap,
                onLongPress: onLongPress,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: bubble,
                ),
              ),
            ),
          ],
        ),
        if (showMeta) _buildMeta(context),
      ],
    );
  }

  Widget _buildMeta(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final mine = message.isMine;
    final faint = cs.onSurface.withValues(alpha: 0.5);

    return Padding(
      padding: EdgeInsets.only(
        top: 3,
        left: mine ? 0 : _avatarSlot + _avatarGap + 6,
        right: mine ? 6 : 0,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _formatTime(message.sentAt),
            style: TextStyle(fontSize: 11.5, color: faint),
          ),
          if (mine) ...[
            const SizedBox(width: 4),
            _statusIcon(cs.primary, faint),
          ],
        ],
      ),
    );
  }

  Widget _statusIcon(Color primary, Color faint) {
    switch (message.status) {
      case MessageStatus.sending:
        return Icon(Icons.schedule_rounded, size: 13, color: faint);
      case MessageStatus.sent:
        return Icon(Icons.done_rounded, size: 14, color: faint);
      case MessageStatus.delivered:
        return Icon(Icons.done_all_rounded, size: 14, color: faint);
      case MessageStatus.read:
        return Icon(Icons.done_all_rounded, size: 14, color: primary);
    }
  }
}

String _formatTime(DateTime t) {
  final h = t.hour.toString().padLeft(2, '0');
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m';
}