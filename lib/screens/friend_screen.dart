import 'package:flutter/material.dart';

import '../components/friend_list_tile.dart';
import '../components/friend_request_card.dart';

class _Person {
  final String name;
  final String? photoUrl;
  final int mutualFriends;
  final String timeAgo;
  final bool isOnline;

  const _Person({
    required this.name,
    this.photoUrl,
    this.mutualFriends = 0,
    this.timeAgo = '',
    this.isOnline = false,
  });
}

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final List<_Person> _requests = const [
    _Person(name: 'Azzarqy', mutualFriends: 5, timeAgo: '2 hari lalu'),
    _Person(name: 'Yael', mutualFriends: 12, timeAgo: '1 minggu lalu'),
    _Person(name: 'Syafiqa', mutualFriends: 0, timeAgo: '3 minggu lalu'),
  ];

  final List<_Person> _friends = [
    const _Person(name: 'Felisia', mutualFriends: 12, isOnline: true),
    const _Person(name: 'Steven', mutualFriends: 3),
    const _Person(name: 'Windriew', mutualFriends: 8, isOnline: true),
    const _Person(name: 'William', mutualFriends: 1),
  ];

  void _showFriendMenu(_Person friend) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person_remove_outlined),
              title: Text('Hapus ${friend.name} dari teman'),
              onTap: () {
                Navigator.pop(context);
                setState(() => _friends.remove(friend));
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Teman',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        children: [
          _sectionTitle('Permintaan pertemanan (${_requests.length})'),
          ..._requests.map(
            (p) => FriendRequestCard(
              key: ValueKey('req-${p.name}'),
              name: p.name,
              photoUrl: p.photoUrl,
              mutualFriends: p.mutualFriends,
              timeAgo: p.timeAgo,
              onConfirm: () => setState(
                () => _friends.add(
                  _Person(name: p.name, mutualFriends: p.mutualFriends),
                ),
              ),
              onDelete: () {},
              onTap: () {},
            ),
          ),
          _sectionTitle('Semua teman (${_friends.length})'),
          ..._friends.map(
            (f) => FriendListTile(
              key: ValueKey('friend-${f.name}'),
              name: f.name,
              photoUrl: f.photoUrl,
              subtitle: f.mutualFriends > 0
                  ? '${f.mutualFriends} teman bersama'
                  : null,
              isOnline: f.isOnline,
              onTap: () {},
              onMoreTap: () => _showFriendMenu(f),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
