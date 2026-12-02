import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/chat_service.dart';
import 'chat_bubble.dart';

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({super.key});

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  final ChatService _service = ChatService.instance;
  final TextEditingController _searchController = TextEditingController();

  late Future<List<UserModel>> _people;
  String _query = '';

  String? _openingUid;

  @override
  void initState() {
    super.initState();
    _people = _service.loadPeople();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _start(UserModel user) async {
    if (_openingUid != null) return;
    setState(() => _openingUid = user.uid);

    try {
      final chat = await _service.openDirectChat(user);
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ChatRoomScreen(chat: chat)),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _openingUid = null);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text("Couldn't open the chat: $error")),
        );
    }
  }

  List<UserModel> _filter(List<UserModel> people) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return people;

    return people.where((user) {
      return user.name.toLowerCase().contains(q) ||
          (user.altName ?? '').toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;

    return Scaffold(
      backgroundColor: theme.cardColor,
      appBar: AppBar(
        backgroundColor: theme.cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'New message',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: onSurface,
          ),
        ),
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: FutureBuilder<List<UserModel>>(
              future: _people,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) return _buildErrorState(snapshot.error);

                final people = _filter(snapshot.data ?? const <UserModel>[]);
                if (people.isEmpty) return _buildEmptyState();

                return ListView.builder(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: people.length,
                  itemBuilder: (context, i) => _buildPersonTile(people[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonTile(UserModel user) {
    final cs = Theme.of(context).colorScheme;
    final hasPhoto = user.photoUrl != null && user.photoUrl!.isNotEmpty;
    final name = user.name.trim().isNotEmpty ? user.name : 'User';
    final alt = user.altName;
    final subtitle = (alt != null && alt.trim().isNotEmpty) ? alt : user.bio;

    return ListTile(
      enabled: _openingUid == null,
      onTap: () => _start(user),
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: const Color(0xFF1877F2),
        backgroundImage: hasPhoto ? NetworkImage(user.photoUrl!) : null,
        child: hasPhoto
            ? null
            : Text(
                name[0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
      ),
      title: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface),
      ),
      subtitle: subtitle.trim().isEmpty
          ? null
          : Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6)),
            ),
      trailing: _openingUid == user.uid
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : null,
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
          hintText: 'Search people',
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
          fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF0F2F5),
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

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            searching ? Icons.search_off_rounded : Icons.people_outline_rounded,
            size: 72,
            color: onSurface.withValues(alpha: 0.25),
          ),
          const SizedBox(height: 12),
          Text(
            searching ? 'No one found' : 'No one to message yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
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
              "Couldn't load people",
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
              onPressed: () => setState(() => _people = _service.loadPeople()),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
