import 'package:facebook/screens/chat_list.dart';
import 'package:facebook/screens/notification.dart';
import 'package:flutter/material.dart';

import '../components/storybar.dart';
import '../models/post_model.dart';
import '../widgets/posts/create_post_box.dart';
import '../widgets/posts/post_tile.dart';

import '../components/feed_list.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<PostModel> _posts = [];

  final String _currentUserId = 'user_001';
  final String _currentUserName = 'Azzarqy';


  void _addPost(String content) {
    final newPost = PostModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: _currentUserId,
      userName: _currentUserName,
      content: content,
      createdAt: DateTime.now(),
    );

    setState(() {
      _posts.insert(0, newPost);
    });
  }

  void _toggleLike(PostModel post) {
    setState(() {
      final index = _posts.indexWhere((item) => item.id == post.id);

      if (index == -1) return;

      final currentPost = _posts[index];

      _posts[index] = currentPost.copyWith(
        isLiked: !currentPost.isLiked,
        likeCount: currentPost.isLiked
            ? currentPost.likeCount - 1
            : currentPost.likeCount + 1,
      );
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Untalk',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsScreen())
              );
            },
            icon: const Icon(Icons.favorite_border, color: Colors.black),
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context, 
                MaterialPageRoute(builder: (_) => const ChatListScreen()),
              );
            },
            icon: const Icon(Icons.chat_bubble_outline, color: Colors.black),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: Column(
        children: [
          const Storybar(),
          const Divider(height: 1, thickness: 0.5, color: Color(0xFFEEEEEE)),
          const Expanded(child: FeedList()),
        ],
      ),
    );
  }
}
