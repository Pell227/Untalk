import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../components/bubble.dart';
import '../models/chat_model.dart';
import '../models/bubble_model.dart';
import '../services/chat_service.dart';
import '../utils/app_colors.dart';

class ChatRoomScreen extends StatefulWidget {
  final ChatModel chat;

  const ChatRoomScreen({super.key, required this.chat});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final ChatService _service = ChatService.instance;
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  StreamSubscription<List<MessageModel>>? _messagesSub;
  StreamSubscription<DateTime?>? _readSub;

  List<MessageModel>? _messages;
  Object? _loadError;
  DateTime? _otherReadAt;
  String? _lastMarkedId;
  bool _firstLoadDone = false;

  String? _selectedId;

  @override
  void initState() {
    super.initState();
    final chat = widget.chat;

    _messagesSub = _service.watchMessages(chat.id).listen(
      (messages) {
        if (!mounted) return;
        setState(() {
          _messages = messages;
          _loadError = null;
        });
        _markReadIfNeeded(messages);
      },
      onError: (Object error) {
        if (mounted) setState(() => _loadError = error);
      },
    );

    final otherId = chat.otherUserId;
    if (otherId != null) {
      _readSub = _service.watchOtherReadAt(chat.id, otherId).listen(
        (readAt) {
          if (mounted) setState(() => _otherReadAt = readAt);
        },
        onError: (Object _) {},
      );
    }

    _markRead();
  }

  @override
  void dispose() {
    _messagesSub?.cancel();
    _readSub?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _markRead() {
    _service.markRead(widget.chat.id).catchError((Object _) {});
  }

  void _markReadIfNeeded(List<MessageModel> messages) {
    String? newestIncomingId;
    for (final m in messages.reversed) {
      if (!m.isMine) {
        newestIncomingId = m.id;
        break;
      }
    }

    final isFirstLoad = !_firstLoadDone;
    _firstLoadDone = true;

    if (newestIncomingId == null || newestIncomingId == _lastMarkedId) return;
    _lastMarkedId = newestIncomingId;
    if (!isFirstLoad) _markRead();
  }

  List<MessageModel> _withReadReceipts(List<MessageModel> messages) {
    final readAt = _otherReadAt;
    if (readAt == null) return messages;

    return [
      for (final m in messages)
        if (m.isMine &&
            m.status == MessageStatus.sent &&
            !m.sentAt.isAfter(readAt))
          m.copyWith(status: MessageStatus.read)
        else
          m,
    ];
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;

    _input.clear();
    setState(() => _selectedId = null);

    _service.sendMessage(widget.chat, text).catchError((Object error) {
      if (!mounted) return;
      if (_input.text.isEmpty) _input.text = text;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text("Couldn't send the message: $error")),
        );
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _openMessageSheet(MessageModel message) {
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
                color: Theme.of(sheetContext)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text('Copy'),
              onTap: () {
                Navigator.pop(sheetContext);
                Clipboard.setData(ClipboardData(text: message.text));
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('Message copied'),
                      duration: Duration(seconds: 2),
                    ),
                  );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final chat = widget.chat;
    final subtitle = _subtitle(chat);

    return Scaffold(
      backgroundColor: theme.cardColor,
      appBar: AppBar(
        backgroundColor: theme.cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        shape: Border(
          bottom: BorderSide(color: cs.onSurface.withValues(alpha: 0.08)),
        ),
        title: Row(
          children: [
            _Avatar(
              label: chat.name,
              url: chat.avatarUrl,
              isGroup: chat.isGroup,
              size: 38,
              showOnline: chat.isOnline,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chat.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Call',
            onPressed: () {
            },
            icon: Icon(Icons.call_rounded, color: cs.primary),
          ),
          IconButton(
            tooltip: 'Video call',
            onPressed: () {
            },
            icon: Icon(Icons.videocam_rounded, color: cs.primary),
          ),
        ],
        // actions: [
        //   IconButton(
        //     tooltip: 'Call',
        //     onPressed: () {
        //     },
        //     icon: Icon(Icons.call_rounded, color: cs.primary),
        //   ),
        //   IconButton(
        //     tooltip: 'Video call',
        //     onPressed: () {
        //     },
        //     icon: Icon(Icons.videocam_rounded, color: cs.primary),
        //   ),
        // ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildBody()),
          _buildInputBar(),
        ],
      ),
    );
  }

  String? _subtitle(ChatModel chat) {
    if (chat.isGroup) return 'Group chat';
    return chat.isOnline ? 'Active now' : null;
  }

  Widget _buildBody() {
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            "Couldn't load the messages.\n$_loadError",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurface.withValues(
                alpha: 0.6,
              ),
            ),
          ),
        ),
      );
    }

    final messages = _messages;
    if (messages == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return _buildMessages(_withReadReceipts(messages));
  }

  Widget _buildMessages(List<MessageModel> messages) {
    if (messages.isEmpty) {
      return Center(
        child: Text(
          'Say hi to ${widget.chat.name} 👋',
          style: TextStyle(
            fontSize: 15,
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      );
    }

    final rows = _buildRows(messages);
    final lastId = messages.last.id;

    return ListView.builder(
      controller: _scroll,
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: rows.length,
      itemBuilder: (context, i) {
        final row = rows[i];

        if (row.date != null) return _DateSeparator(date: row.date!);

        final m = row.message!;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            10,
            row.isFirstInGroup ? 8 : 1.5,
            10,
            0,
          ),
          child: ChatBubble(
            message: m,
            isFirstInGroup: row.isFirstInGroup,
            isLastInGroup: row.isLastInGroup,
            showMeta: m.id == _selectedId || m.id == lastId,
            showSenderName:
                widget.chat.isGroup && !m.isMine && row.isFirstInGroup,
            avatar: m.isMine
                ? null
                : _Avatar(
                    label: m.senderName ?? widget.chat.name,
                    url: widget.chat.isGroup ? null : widget.chat.avatarUrl,
                    size: 28,
                  ),
            onTap: () => setState(
              () => _selectedId = _selectedId == m.id ? null : m.id,
            ),
            onLongPress: () => _openMessageSheet(m),
          ),
        );
      },
    );
  }

  List<_Row> _buildRows(List<MessageModel> messages) {
    final rows = <_Row>[];

    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      final prev = i > 0 ? messages[i - 1] : null;
      final next = i < messages.length - 1 ? messages[i + 1] : null;

      if (prev == null || !_sameDay(prev.sentAt, m.sentAt)) {
        rows.add(_Row.date(m.sentAt));
      }
      rows.add(
        _Row.message(
          m,
          isFirstInGroup: prev == null || !_sameGroup(prev, m),
          isLastInGroup: next == null || !_sameGroup(m, next),
        ),
      );
    }
    return rows.reversed.toList();
  }

  bool _sameGroup(MessageModel a, MessageModel b) =>
      a.isMine == b.isMine &&
      a.senderName == b.senderName &&
      _sameDay(a.sentAt, b.sentAt) &&
      b.sentAt.difference(a.sentAt).inMinutes < 5;

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Widget _buildInputBar() {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final hasText = _input.text.trim().isNotEmpty;

    return Material(
      color: theme.cardColor,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 10, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                tooltip: 'Attach',
                onPressed: () {
                },
                icon: Icon(Icons.add_circle_rounded, color: cs.primary),
              ),
              Expanded(
                child: TextField(
                  controller: _input,
                  onChanged: (_) => setState(() {}),
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Message',
                    hintStyle: TextStyle(
                      color: cs.onSurface.withValues(alpha: 0.5),
                    ),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF2A2A2A)
                        : const Color(0xFFF0F2F5),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 1),
                child: GestureDetector(
                  onTap: hasText ? _send : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: hasText ? AppColors.gradient : null,
                      color: hasText
                          ? null
                          : cs.onSurface.withValues(alpha: 0.15),
                    ),
                    child: Icon(
                      Icons.send_rounded,
                      size: 20,
                      color: hasText
                          ? Colors.white
                          : cs.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row {
  final DateTime? date;
  final MessageModel? message;
  final bool isFirstInGroup;
  final bool isLastInGroup;

  _Row.date(this.date)
      : message = null,
        isFirstInGroup = true,
        isLastInGroup = true;

  _Row.message(
    this.message, {
    required this.isFirstInGroup,
    required this.isLastInGroup,
  }) : date = null;
}

class _DateSeparator extends StatelessWidget {
  final DateTime date;
  const _DateSeparator({required this.date});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: Text(
          _dayLabel(date),
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final base = '${weekdays[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
    return d.year == now.year ? base : '$base ${d.year}';
  }
}

class _Avatar extends StatelessWidget {
  final String label;
  final String? url;
  final bool isGroup;
  final double size;
  final bool showOnline;

  const _Avatar({
    required this.label,
    this.url,
    this.isGroup = false,
    required this.size,
    this.showOnline = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = url != null && url!.isNotEmpty;
    final ringColor = Theme.of(context).cardColor;

    Widget? child;
    if (!hasPhoto) {
      child = isGroup
          ? Icon(Icons.groups_rounded, color: Colors.white, size: size * 0.55)
          : Text(
              label.isNotEmpty ? label[0].toUpperCase() : 'U',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: size * 0.42,
              ),
            );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: size / 2,
            backgroundColor: const Color(0xFF1877F2),
            backgroundImage: hasPhoto ? NetworkImage(url!) : null,
            child: child,
          ),
          if (showOnline)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: size * 0.3,
                height: size * 0.3,
                decoration: BoxDecoration(
                  color: const Color(0xFF31A24C),
                  shape: BoxShape.circle,
                  border: Border.all(color: ringColor, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}