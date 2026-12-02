import 'package:facebook/screens/chat_bubble.dart';
import 'package:flutter/material.dart';

import '../components/chat.dart';
import '../models/chat_model.dart';
import '../utils/chat_utils.dart';
import '../components/bubble.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  List<ChatModel> get _chats => chatsNotifier.value;

  @override
  void initState() {
    super.initState();
    chatsNotifier.addListener(_onChatsChanged);
  }

  @override
  void dispose() {
    chatsNotifier.removeListener(_onChatsChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onChatsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadChats() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    chatsNotifier.value = sampleChats();
  }

  List<ChatModel> get _visibleChats {
    final q = _query.trim().toLowerCase();
    final list = _chats
        .where((c) => q.isEmpty || c.name.toLowerCase().contains(q))
        .toList();

    list.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.lastMessageAt.compareTo(a.lastMessageAt);
    });
    return list;
  }

  void _update(String id, ChatModel Function(ChatModel) fn) {
    chatsNotifier.value = [
      for (final c in _chats) c.id == id ? fn(c) : c,
    ];
  }

  void _delete(ChatModel chat) {
    chatsNotifier.value = _chats.where((c) => c.id != chat.id).toList();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Chat with ${chat.name} deleted'),
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => chatsNotifier.value = [..._chats, chat],
          ),
        ),
      );
  }

  void _openChat(ChatModel chat) {
    _update(chat.id, (c) => c.copyWith(unreadCount: 0));
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatRoomScreen(chat: chat)),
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
                  () => _update(
                    chat.id,
                    (c) => c.copyWith(unreadCount: c.hasUnread ? 0 : 1),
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
                  () => _update(chat.id, (c) => c.copyWith(isPinned: !c.isPinned)),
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
                  () => _update(chat.id, (c) => c.copyWith(isMuted: !c.isMuted)),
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
            onPressed: () {
            },
            icon: Icon(Icons.edit_square, color: onSurface),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadChats,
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
            ],
          ),
        ),
      ],
    );
  }

  List<ChatModel> _sampleData() {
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
}