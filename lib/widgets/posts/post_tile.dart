import 'package:flutter/material.dart';

import '../../models/post_model.dart';
import 'reaction_button.dart';
import 'comment_section.dart';

class PostTile extends StatefulWidget {
  final PostModel post;
  final VoidCallback? onLike;
  final VoidCallback? onComment;
  final VoidCallback? onShare;
  final VoidCallback? onSave;

  const PostTile({
    super.key,
    required this.post,
    this.onLike,
    this.onComment,
    this.onShare,
    this.onSave,
  });

  @override
  State<PostTile> createState() => _PostTileState();
}

class _PostTileState extends State<PostTile> {
  bool _showComments = false;

  @override
  Widget build(BuildContext context) {
    final post = widget.post;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile and post information
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFF1877F2),
                  backgroundImage:
                      post.avatarUrl != null && post.avatarUrl!.isNotEmpty
                      ? NetworkImage(post.avatarUrl!)
                      : null,
                  child: post.avatarUrl == null || post.avatarUrl!.isEmpty
                      ? Text(
                          post.userName.isNotEmpty
                              ? post.userName[0].toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.userName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Colors.black,
                        ),
                      ),

                      const SizedBox(height: 2),

                      Text(
                        _formatTime(post.createdAt),
                        style: const TextStyle(
                          color: Color(0xFF65676B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.more_horiz, color: Color(0xFF65676B)),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Post content
            Text(
              post.content,
              style: const TextStyle(fontSize: 16, color: Colors.black),
            ),

            const SizedBox(height: 16),

            // Like information
            if (post.likeCount > 0) ...[
              Row(
                children: [
                  const Icon(
                    Icons.thumb_up,
                    color: Color(0xFF1877F2),
                    size: 18,
                  ),

                  const SizedBox(width: 6),

                  Text(
                    '${post.likeCount}',
                    style: const TextStyle(
                      color: Color(0xFF65676B),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),
            ],

            const Divider(height: 1),

            const SizedBox(height: 5),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    icon: post.isLiked
                        ? Icons.thumb_up
                        : Icons.thumb_up_outlined,
                    label: 'Like',
                    color: post.isLiked
                        ? const Color(0xFF1877F2)
                        : const Color(0xFF65676B),
                    onTap: widget.onLike,
                  ),
                ),

                Expanded(
                  child: _buildActionButton(
                    icon: Icons.comment_outlined,
                    label: 'Comment',
                    color: const Color(0xFF65676B),
                    onTap: () {
                      setState(() {
                        _showComments = !_showComments;
                      });

                      widget.onComment?.call();
                    },
                  ),
                ),

                Expanded(
                  child: _buildActionButton(
                    icon: Icons.share_outlined,
                    label: 'Share',
                    color: const Color(0xFF65676B),
                    onTap: widget.onShare,
                  ),
                ),
              ],
            ),

            // Comment section
            if (_showComments) ...[
              const Divider(height: 1),

              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: CommentSection(
                  currentUserName: 'Azzarqy',
                  postId: widget.post.id,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),

            const SizedBox(width: 6),

            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }
}
