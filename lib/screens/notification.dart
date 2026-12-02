import 'package:flutter/material.dart';
import '../components/notification.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationService _service = NotificationService();
  late Stream<List<NotificationModel>> _stream;
  bool _unreadOnly = false;

  final Set<String> _removedIds = {};

  @override
  void initState() {
    super.initState();
    _stream = _service.watchNotifications();
  }

  Future<void> _guard(
    Future<void> Function() action, {
    VoidCallback? onError,
  }) async {
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      onError?.call();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Something went wrong: $error')));
    }
  }

  Future<void> _refresh() async {
    try {
      await _service.refresh();
    } catch (_) {
      // Offline or a hiccup: the live listener keeps what it already has.
    }
  }

  void _markAllRead(List<NotificationModel> items) {
    final unreadIds = items.where((n) => !n.isRead).map((n) => n.id).toList();
    if (unreadIds.isEmpty) return;
    _guard(() => _service.markAllRead(unreadIds));
  }

  void _remove(NotificationModel n) {
    setState(() => _removedIds.add(n.id));
    _guard(
      () => _service.delete(n.id),
      onError: () => setState(() => _removedIds.remove(n.id)),
    );

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Notification removed'),
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              _guard(() => _service.restore(n));
              if (mounted) setState(() => _removedIds.remove(n.id));
            },
          ),
        ),
      );
  }

  void _openMoreSheet(NotificationModel n) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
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
                color: Theme.of(
                  sheetContext,
                ).colorScheme.onSurface.withValues(alpha: 0.2),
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
                _guard(() => _service.setRead(n.id, !n.isRead));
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
    if (n.isRead) return;
    _guard(() => _service.setRead(n.id, true));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<NotificationModel>>(
      stream: _stream,
      builder: (context, snapshot) {
        final items = (snapshot.data ?? const <NotificationModel>[])
            .where((n) => !_removedIds.contains(n.id))
            .where((n) => shouldEmitNotification(n.type))
            .toList();

        final visible = _unreadOnly
            ? items.where((n) => !n.isRead).toList()
            : items;

        final fresh = visible.where((n) => !n.isRead).toList();
        final earlier = visible.where((n) => n.isRead).toList();
        final hasUnread = items.any((n) => !n.isRead);

        final rows = <Object>[
          if (fresh.isNotEmpty) ...['New', ...fresh],
          if (earlier.isNotEmpty) ...['Earlier', ...earlier],
        ];

        final theme = Theme.of(context);
        final onSurface = theme.colorScheme.onSurface;

        return Scaffold(
          backgroundColor: theme.cardColor,
          appBar: AppBar(
            backgroundColor: theme.cardColor,
            foregroundColor: onSurface,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            title: Text(
              'Notifications',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: onSurface,
              ),
            ),
            actions: [
              TextButton(
                onPressed: hasUnread ? () => _markAllRead(items) : null,
                child: const Text('Mark all read'),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: Column(
            children: [
              _buildFilterChips(),
              Expanded(child: _buildBody(snapshot, rows)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(
    AsyncSnapshot<List<NotificationModel>> snapshot,
    List<Object> rows,
  ) {
    if (snapshot.hasError) return _buildErrorState(snapshot.error);

    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: rows.isEmpty ? _buildEmptyState() : _buildList(rows),
    );
  }

  Widget _buildList(List<Object> rows) {
    return ListView.builder(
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
            onAccept: () => _guard(
              () => _service.setRequestStatus(
                n.id,
                FriendRequestStatus.accepted,
              ),
            ),
            onDecline: () => _guard(
              () => _service.setRequestStatus(
                n.id,
                FriendRequestStatus.declined,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterChips() {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final onSurface = theme.colorScheme.onSurface;
    final chipColor = theme.brightness == Brightness.dark
        ? const Color(0xFF2A2A2A)
        : const Color(0xFFF0F2F5);

    Widget chip(String label, bool selected, VoidCallback onTap) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
          showCheckmark: false,
          selectedColor: primary.withValues(alpha: 0.15),
          backgroundColor: chipColor,
          side: BorderSide.none,
          labelStyle: TextStyle(
            fontWeight: FontWeight.w600,
            color: selected ? primary : onSurface,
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
    final onSurface = Theme.of(context).colorScheme.onSurface;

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
                color: onSurface.withValues(alpha: 0.25),
              ),
              const SizedBox(height: 12),
              Text(
                _unreadOnly ? 'No unread notifications' : 'No notifications yet',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(Object? error) {
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 56,
              color: onSurface.withValues(alpha: 0.25),
            ),
            const SizedBox(height: 12),
            Text(
              "Couldn't load notifications",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$error',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: onSurface.withValues(alpha: 0.45),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () =>
                  setState(() => _stream = _service.watchNotifications()),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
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
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }
}
