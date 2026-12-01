import 'package:flutter/material.dart';

import '../models/notification_model.dart';

/// A single row in the notifications list.
///
/// The tile is "dumb": it only displays [notification] and reports taps
/// through callbacks. State changes (mark as read, accept request, ...) are
/// handled by whoever owns the list.
class NotificationTile extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback? onTap;
  final VoidCallback? onMore;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  const NotificationTile({
    super.key,
    required this.notification,
    this.onTap,
    this.onMore,
    this.onAccept,
    this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final n = notification;

    return Material(
      color: n.isRead ? Colors.white : primary.withValues(alpha: 0.08),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AvatarWithBadge(notification: n),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildMessage(),
                    const SizedBox(height: 3),
                    Text(
                      _timeAgo(n.createdAt),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: n.isRead ? FontWeight.w400 : FontWeight.w600,
                        color: n.isRead ? Colors.black54 : primary,
                      ),
                    ),
                    if (n.type == NotificationType.friendRequest)
                      _buildRequestArea(context),
                  ],
                ),
              ),
              _buildTrailing(primary),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Message text: **Actor** action "preview"
  // ---------------------------------------------------------------------------
  Widget _buildMessage() {
    final n = notification;
    const base = TextStyle(fontSize: 14.5, color: Colors.black87, height: 1.3);
    const bold = TextStyle(fontWeight: FontWeight.w700, color: Colors.black);

    final hasPreview = n.preview != null && n.preview!.trim().isNotEmpty;

    // System notifications have no human actor; the preview is the message.
    if (n.type == NotificationType.system) {
      return RichText(
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          style: base,
          children: [
            TextSpan(text: n.actorName, style: bold),
            if (hasPreview) TextSpan(text: ' ${n.preview}'),
          ],
        ),
      );
    }

    final showPreview = hasPreview &&
        (n.type == NotificationType.comment ||
            n.type == NotificationType.reply ||
            n.type == NotificationType.mention);

    return RichText(
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: base,
        children: [
          TextSpan(text: n.actorName, style: bold),
          TextSpan(text: ' ${_actionText(n.type)}'),
          if (showPreview) TextSpan(text: ' “${n.preview}”'),
        ],
      ),
    );
  }

  String _actionText(NotificationType type) {
    switch (type) {
      case NotificationType.like:
        return 'liked your post.';
      case NotificationType.comment:
        return 'commented on your post:';
      case NotificationType.reply:
        return 'replied to your comment:';
      case NotificationType.mention:
        return 'mentioned you in a comment:';
      case NotificationType.share:
        return 'shared your post.';
      case NotificationType.follow:
        return 'started following you.';
      case NotificationType.friendRequest:
        return 'sent you a friend request.';
      case NotificationType.friendAccepted:
        return 'accepted your friend request.';
      case NotificationType.tag:
        return 'tagged you in a post.';
      case NotificationType.system:
        return '';
    }
  }

  // ---------------------------------------------------------------------------
  // Friend request: Confirm / Delete buttons, or the result once answered.
  // ---------------------------------------------------------------------------
  Widget _buildRequestArea(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    switch (notification.requestStatus) {
      case FriendRequestStatus.accepted:
        return const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text(
            'You are now friends',
            style: TextStyle(fontSize: 13.5, color: Colors.black54),
          ),
        );
      case FriendRequestStatus.declined:
        return const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text(
            'Request removed',
            style: TextStyle(fontSize: 13.5, color: Colors.black54),
          ),
        );
      case FriendRequestStatus.pending:
        return Padding(
          padding: const EdgeInsets.only(top: 8, right: 8),
          child: Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onAccept,
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    minimumSize: const Size.fromHeight(36),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Confirm',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: onDecline,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE4E6EB),
                    foregroundColor: Colors.black87,
                    minimumSize: const Size.fromHeight(36),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Delete',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }

  // ---------------------------------------------------------------------------
  // Right side: "..." button, plus an unread dot underneath it.
  // ---------------------------------------------------------------------------
  Widget _buildTrailing(Color primary) {
    return Column(
      children: [
        IconButton(
          onPressed: onMore,
          tooltip: 'More options',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.more_horiz, color: Colors.black54),
        ),
        if (!notification.isRead)
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: primary, shape: BoxShape.circle),
          ),
      ],
    );
  }
}

// =============================================================================
// Avatar with a small icon in the corner showing the notification type.
// =============================================================================
class _AvatarWithBadge extends StatelessWidget {
  final NotificationModel notification;
  const _AvatarWithBadge({required this.notification});

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final meta = _typeMeta(n.type);
    final hasAvatar = n.actorAvatarUrl != null && n.actorAvatarUrl!.isNotEmpty;

    return SizedBox(
      width: 58,
      height: 58,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: 27,
            backgroundColor: const Color(0xFF1877F2),
            backgroundImage: hasAvatar ? NetworkImage(n.actorAvatarUrl!) : null,
            child: hasAvatar
                ? null
                : Text(
                    n.actorName.isNotEmpty ? n.actorName[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: meta.color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Icon(meta.icon, size: 13, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  ({IconData icon, Color color}) _typeMeta(NotificationType type) {
    switch (type) {
      case NotificationType.like:
        return (icon: Icons.thumb_up_alt_rounded, color: const Color(0xFF1877F2));
      case NotificationType.comment:
      case NotificationType.reply:
        return (icon: Icons.chat_bubble_rounded, color: const Color(0xFF2ABA66));
      case NotificationType.mention:
        return (icon: Icons.alternate_email_rounded, color: const Color(0xFFF7B928));
      case NotificationType.share:
        return (icon: Icons.share_rounded, color: const Color(0xFF8E44AD));
      case NotificationType.follow:
        return (icon: Icons.person_add_alt_1_rounded, color: const Color(0xFF1877F2));
      case NotificationType.friendRequest:
      case NotificationType.friendAccepted:
        return (icon: Icons.people_alt_rounded, color: const Color(0xFF1877F2));
      case NotificationType.tag:
        return (icon: Icons.local_offer_rounded, color: const Color(0xFFE41E3F));
      case NotificationType.system:
        return (icon: Icons.campaign_rounded, color: const Color(0xFF65676B));
    }
  }
}

// =============================================================================
// "5m", "3h", "2d", "4w" ... style timestamp.
// =============================================================================
String _timeAgo(DateTime time) {
  final diff = DateTime.now().difference(time);

  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  if (diff.inDays < 365) return '${diff.inDays ~/ 7}w';
  return '${diff.inDays ~/ 365}y';
}