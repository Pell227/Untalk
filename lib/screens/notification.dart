import 'package:flutter/material.dart';

import '../components/notification.dart';
import '../models/notification_model.dart';

/// Page that lists every notification the user has.
///
/// Currently uses sample data. Replace [_loadNotifications] with a Firestore
/// query when the backend side is ready.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late List<NotificationModel> _items;
  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();
    _items = _sampleData();
  }

  // TODO: replace with a real Firestore fetch.
  Future<void> _loadNotifications() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => _items = _sampleData());
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------
  void _update(String id, NotificationModel Function(NotificationModel) fn) {
    setState(() {
      final i = _items.indexWhere((n) => n.id == id);
      if (i != -1) _items[i] = fn(_items[i]);
    });
  }

  void _markAllRead() {
    setState(() {
      _items = _items.map((n) => n.copyWith(isRead: true)).toList();
    });
  }

  void _remove(NotificationModel n) {
    setState(() => _items.removeWhere((item) => item.id == n.id));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Notification removed'),
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => setState(() {
              _items.add(n);
              _items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            }),
          ),
        ),
      );
  }

  void _openMoreSheet(NotificationModel n) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(
                n.isRead
                    ? Icons.mark_email_unread_outlined
                    : Icons.done_rounded,
              ),
              title: Text(n.isRead ? 'Mark as unread' : 'Mark as read'),
              onTap: () {
                Navigator.pop(sheetContext);
                _update(n.id, (x) => x.copyWith(isRead: !x.isRead));
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('Remove this notification'),
              onTap: () {
                Navigator.pop(sheetContext);
                _remove(n);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _onTapNotification(NotificationModel n) {
    _update(n.id, (x) => x.copyWith(isRead: true));
    // TODO: navigate to the related post / profile depending on n.type.
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final visible = _unreadOnly
        ? _items.where((n) => !n.isRead).toList()
        : List<NotificationModel>.of(_items);

    final fresh = visible.where((n) => !n.isRead).toList();
    final earlier = visible.where((n) => n.isRead).toList();
    final hasUnread = _items.any((n) => !n.isRead);

    // Flat list of rows: String = section header, NotificationModel = tile.
    final rows = <Object>[
      if (fresh.isNotEmpty) ...['New', ...fresh],
      if (earlier.isNotEmpty) ...['Earlier', ...earlier],
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        actions: [
          TextButton(
            onPressed: hasUnread ? _markAllRead : null,
            child: const Text('Mark all read'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          _buildFilterChips(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadNotifications,
              child: rows.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: rows.length,
                      itemBuilder: (context, i) {
                        final row = rows[i];
                        if (row is String) return _SectionHeader(title: row);

                        final n = row as NotificationModel;
                        return Dismissible(
                          key: ValueKey(n.id),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) => _remove(n),
                          background: Container(
                            color: const Color(0xFFE41E3F),
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.white,
                            ),
                          ),
                          child: NotificationTile(
                            notification: n,
                            onTap: () => _onTapNotification(n),
                            onMore: () => _openMoreSheet(n),
                            onAccept: () => _update(
                              n.id,
                              (x) => x.copyWith(
                                isRead: true,
                                requestStatus: FriendRequestStatus.accepted,
                              ),
                            ),
                            onDecline: () => _update(
                              n.id,
                              (x) => x.copyWith(
                                isRead: true,
                                requestStatus: FriendRequestStatus.declined,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final primary = Theme.of(context).colorScheme.primary;

    Widget chip(String label, bool selected, VoidCallback onTap) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
          showCheckmark: false,
          selectedColor: primary.withValues(alpha: 0.15),
          backgroundColor: const Color(0xFFF0F2F5),
          side: BorderSide.none,
          labelStyle: TextStyle(
            fontWeight: FontWeight.w600,
            color: selected ? primary : Colors.black87,
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Row(
          children: [
            chip('All', !_unreadOnly, () => setState(() => _unreadOnly = false)),
            chip('Unread', _unreadOnly, () => setState(() => _unreadOnly = true)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    // Wrapped in a ListView so pull-to-refresh still works when empty.
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.5,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                size: 72,
                color: Colors.black26,
              ),
              const SizedBox(height: 12),
              Text(
                _unreadOnly ? 'No unread notifications' : 'No notifications yet',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Sample data (remove once connected to Firestore)
  // ---------------------------------------------------------------------------
  List<NotificationModel> _sampleData() {
    final now = DateTime.now();
    return [
      NotificationModel(
        id: 'n1',
        type: NotificationType.friendRequest,
        actorName: 'Felisia',
        createdAt: now.subtract(const Duration(minutes: 4)),
      ),
      NotificationModel(
        id: 'n2',
        type: NotificationType.comment,
        actorName: 'Yael',
        preview: 'This looks amazing, where was it taken?',
        createdAt: now.subtract(const Duration(minutes: 25)),
      ),
      NotificationModel(
        id: 'n3',
        type: NotificationType.like,
        actorName: 'William',
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      NotificationModel(
        id: 'n4',
        type: NotificationType.mention,
        actorName: 'Azzarqy',
        preview: '@you check this out!',
        createdAt: now.subtract(const Duration(hours: 5)),
        isRead: true,
      ),
      NotificationModel(
        id: 'n5',
        type: NotificationType.follow,
        actorName: 'Budi',
        createdAt: now.subtract(const Duration(days: 1)),
        isRead: true,
      ),
      NotificationModel(
        id: 'n6',
        type: NotificationType.share,
        actorName: 'Sinta',
        createdAt: now.subtract(const Duration(days: 2)),
        isRead: true,
      ),
      NotificationModel(
        id: 'n7',
        type: NotificationType.system,
        actorName: 'Untalk',
        preview: 'We noticed a new login to your account.',
        createdAt: now.subtract(const Duration(days: 9)),
        isRead: true,
      ),
    ];
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: Colors.black,
        ),
      ),
    );
  }
}