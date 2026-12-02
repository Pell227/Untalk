import 'package:facebook/screens/chat_bubble.dart';
import 'package:flutter/material.dart';

import '../components/chat.dart';
import '../models/chat_model.dart';
import '../services/chat_service.dart';
import '../utils/chat_utils.dart';
import 'new_chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final ChatService _service = ChatService.instance;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  final Set<String> _removedIds = {};

  List<ChatModel> get _chats => chatsNotifier.value;

  @override
  void initState() {
    super.initState();
    chatsNotifier.addListener(_onChatsChanged);
    chatsErrorNotifier.addListener(_onChatsChanged);
  }

  @override
  void dispose() {
    chatsNotifier.removeListener(_onChatsChanged);
    chatsErrorNotifier.removeListener(_onChatsChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onChatsChanged() {
    if (!mounted) return;

    final ids = _chats.map((c) => c.id).toSet();
    _removedIds.removeWhere((id) => !ids.contains(id));

    setState(() {});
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
    }
  }

  List<ChatModel> get _visibleChats {
    final q = _query.trim().toLowerCase();
    final list = _chats
        .where((c) => !_removedIds.contains(c.id))
        .where((c) => q.isEmpty || c.name.toLowerCase().contains(q))
        .toList();

    list.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.lastMessageAt.compareTo(a.lastMessageAt);
    });
    return list;
  }

  void _delete(ChatModel chat) {
    setState(() => _removedIds.add(chat.id));
    _guard(
      () => _service.setHidden(chat.id, true),
      onError: () => setState(() => _removedIds.remove(chat.id)),
    );

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Chat with ${chat.name} deleted'),
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              _guard(() => _service.setHidden(chat.id, false));
              if (mounted) setState(() => _removedIds.remove(chat.id));
            },
          ),
        ),
      );
  }

  void _openChat(ChatModel chat) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatRoomScreen(chat: chat)),
    );
  }

  void _openNewChat() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NewChatScreen()),
    );
  }

  void _openOptionsSheet(ChatModel chat) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        void run(VoidCallback action) {
          Navigator.pop(sheetContext);
          action();
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(sheetContext)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(
                  chat.hasUnread
                      ? Icons.done_all_rounded
                      : Icons.mark_chat_unread_outlined,
                ),
                title: Text(chat.hasUnread ? 'Mark as read' : 'Mark as unread'),
                onTap: () => run(
                  () => _guard(
                    () => chat.hasUnread
                        ? _service.markRead(chat.id)
                        : _service.setUnread(chat.id, 1),
                  ),
                ),
              ),
              ListTile(
                leading: Icon(
                  chat.isPinned
                      ? Icons.push_pin_outlined
                      : Icons.push_pin_rounded,
                ),
                title: Text(chat.isPinned ? 'Unpin' : 'Pin to top'),
                onTap: () => run(
                  () => _guard(
                    () => _service.setPinned(chat.id, !chat.isPinned),
                  ),
                ),
              ),
              ListTile(
                leading: Icon(
                  chat.isMuted
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                ),
                title: Text(chat.isMuted ? 'Unmute' : 'Mute notifications'),
                onTap: () => run(
                  () => _guard(
                    () => _service.setMuted(chat.id, !chat.isMuted),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFE41E3F),
                ),
                title: const Text(
                  'Delete chat',
                  style: TextStyle(color: Color(0xFFE41E3F)),
                ),
                onTap: () => run(() => _delete(chat)),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final chats = _visibleChats;
    final error = chatsErrorNotifier.value;
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;

    return Scaffold(
      backgroundColor: theme.cardColor,
      appBar: AppBar(
        backgroundColor: theme.cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Chats',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: onSurface,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'New message',
            onPressed: _openNewChat,
            icon: Icon(Icons.edit_square, color: onSurface),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: error != null && chats.isEmpty
                ? _buildErrorState(error)
                : RefreshIndicator(
                    onRefresh: _refresh,
                    child: chats.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: chats.length,
                            itemBuilder: (context, i) {
                              final chat = chats[i];
                              return Dismissible(
                                key: ValueKey(chat.id),
                                direction: DismissDirection.endToStart,
                                onDismissed: (_) => _delete(chat),
                                background: Container(
                                  color: const Color(0xFFE41E3F),
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  child: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                                child: ChatListTile(
                                  chat: chat,
                                  onTap: () => _openChat(chat),
                                  onLongPress: () => _openOptionsSheet(chat),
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

  Widget _buildSearchBar() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hint = theme.colorScheme.onSurface.withValues(alpha: 0.5);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _query = value),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search chats',
          hintStyle: TextStyle(color: hint),
          prefixIcon: Icon(Icons.search_rounded, color: hint),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  icon: Icon(Icons.close_rounded, color: hint),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                ),
          filled: true,
          fillColor: isDark ? const Color(0xFF2A2A2A) : Color(0xFFF0F2F5),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final searching = _query.trim().isNotEmpty;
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
                searching
                    ? Icons.search_off_rounded
                    : Icons.chat_bubble_outline_rounded,
                size: 72,
                color: onSurface.withValues(alpha: 0.25),
              ),
              const SizedBox(height: 12),
              Text(
                searching ? 'No chats found' : 'No conversations yet',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: onSurface.withValues(alpha: 0.6),
                ),
              ),
              if (!searching) ...[
                const SizedBox(height: 4),
                Text(
                  'Tap the pencil to start one.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: onSurface.withValues(alpha: 0.45),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(Object error) {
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
              "Couldn't load your chats",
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
              onPressed: _service.retry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
