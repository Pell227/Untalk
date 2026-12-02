import 'package:flutter/material.dart';

enum _RequestStatus { pending, confirmed, deleted }

class FriendRequestCard extends StatefulWidget {
  final String name;
  final String? photoUrl;
  final int mutualFriends;
  final String? timeAgo;
  final VoidCallback? onConfirm;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  const FriendRequestCard({
    super.key,
    required this.name,
    this.photoUrl,
    this.mutualFriends = 0,
    this.timeAgo,
    this.onConfirm,
    this.onDelete,
    this.onTap,
  });

  @override
  State<FriendRequestCard> createState() => _FriendRequestCardState();
}

class _FriendRequestCardState extends State<FriendRequestCard> {
  static const _purple = Color(0xFFAB1FCA);
  static const _coral = Color(0xFFF87572);

  _RequestStatus _status = _RequestStatus.pending;

  void _confirm() {
    setState(() => _status = _RequestStatus.confirmed);
    widget.onConfirm?.call();
  }

  void _delete() {
    setState(() => _status = _RequestStatus.deleted);
    widget.onDelete?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final onSurface = theme.colorScheme.onSurface;
    final mutedText = onSurface.withValues(alpha: 0.6);

    final hasPhoto = widget.photoUrl != null && widget.photoUrl!.isNotEmpty;
    final initial = widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?';
    final mutualText = widget.mutualFriends > 0
        ? '${widget.mutualFriends} teman bersama'
        : 'Belum ada teman bersama';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          GestureDetector(
            onTap: widget.onTap,
            child: CircleAvatar(
              radius: 36,
              backgroundColor: _purple.withValues(alpha: 0.15),
              backgroundImage: hasPhoto ? NetworkImage(widget.photoUrl!) : null,
              child: hasPhoto
                  ? null
                  : Text(
                      initial,
                      style: const TextStyle(
                        color: _purple,
                        fontWeight: FontWeight.bold,
                        fontSize: 26,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: widget.onTap,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: onSurface,
                          ),
                        ),
                      ),
                      if (widget.timeAgo != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Text(
                            widget.timeAgo!,
                            style: TextStyle(fontSize: 12, color: mutedText),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  mutualText,
                  style: TextStyle(fontSize: 13, color: mutedText),
                ),
                const SizedBox(height: 10),

                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _status == _RequestStatus.pending
                      ? Row(
                          key: const ValueKey('actions'),
                          children: [
                            Expanded(
                              child: Container(
                                height: 38,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [_purple, _coral],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: ElevatedButton(
                                  onPressed: _confirm,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    elevation: 0,
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                  child: const Text(
                                    'Konfirmasi',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SizedBox(
                                height: 38,
                                child: ElevatedButton(
                                  onPressed: _delete,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isDark
                                        ? const Color(0xFF2A2A2A)
                                        : Colors.grey.shade200,
                                    shadowColor: Colors.transparent,
                                    elevation: 0,
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                  child: Text(
                                    'Hapus',
                                    style: TextStyle(
                                      color: onSurface,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : Padding(
                          key: const ValueKey('result'),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            _status == _RequestStatus.confirmed
                                ? 'Permintaan pertemanan diterima'
                                : 'Permintaan pertemanan dihapus',
                            style: TextStyle(
                              fontSize: 13,
                              color: mutedText,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
