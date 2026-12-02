
import 'dart:io';

import 'package:flutter/material.dart';

class CreatePostBox extends StatefulWidget {
  final String userName;
  final String? avatarUrl;
  final Future<void> Function(String content, String? imagePath) onPost;
  final VoidCallback? onPhotoTap;
  final bool isPickingPhoto;
  final bool isUploading;
  final String? selectedImagePath;
  final VoidCallback? onRemovePhoto;

  const CreatePostBox({
    super.key,
    required this.userName,
    required this.onPost,
    this.avatarUrl,
    this.onPhotoTap,
    this.isPickingPhoto = false,
    this.isUploading = false,
    this.selectedImagePath,
    this.onRemovePhoto,
  });

  @override
  State<CreatePostBox> createState() => _CreatePostBoxState();
}

class _CreatePostBoxState extends State<CreatePostBox> {
  final TextEditingController _controller = TextEditingController();

  bool get _canPost =>
      !widget.isUploading &&
      !widget.isPickingPhoto &&
      (_controller.text.trim().isNotEmpty ||
          widget.selectedImagePath != null);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_canPost) return;

    final content = _controller.text.trim();
    final imagePath = widget.selectedImagePath;

    try {
      await widget.onPost(content, imagePath);

      if (!mounted) return;

      _controller.clear();
      FocusScope.of(context).unfocus();
      setState(() {});
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuat postingan: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: const Color(0xFF1877F2),
                  backgroundImage: widget.avatarUrl != null
                      ? NetworkImage(widget.avatarUrl!)
                      : null,
                  child: widget.avatarUrl == null
                      ? Text(
                          widget.userName.isEmpty
                              ? 'U'
                              : widget.userName[0].toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText:
                          "What's on your mind, ${widget.userName}?",
                      filled: true,
                      fillColor: const Color(0xFFF0F2F5),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            if (widget.selectedImagePath != null) ...[
              const SizedBox(height: 10),
              Stack(
                alignment: Alignment.topRight,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(widget.selectedImagePath!),
                      width: double.infinity,
                      height: 190,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 190,
                          width: double.infinity,
                          color: Colors.grey.shade200,
                          alignment: Alignment.center,
                          child: const Text(
                            'Gagal menampilkan foto',
                          ),
                        );
                      },
                    ),
                  ),
                  IconButton(
                    onPressed: widget.isUploading
                        ? null
                        : widget.onRemovePhoto,
                    icon: const Icon(
                      Icons.cancel,
                      color: Colors.white,
                    ),
                    tooltip: 'Remove photo',
                  ),
                ],
              ),
            ],

            const SizedBox(height: 12),
            const Divider(height: 1),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                TextButton.icon(
                  onPressed:
                      widget.isPickingPhoto || widget.isUploading
                          ? null
                          : widget.onPhotoTap,
                  icon: const Icon(
                    Icons.photo_library,
                    color: Color(0xFF45BD62),
                  ),
                  label: const Text('Photo'),
                ),
                TextButton.icon(
                  onPressed: null,
                  icon: const Icon(
                    Icons.videocam,
                    color: Color(0xFFF3425F),
                  ),
                  label: const Text('Live video'),
                ),
                TextButton.icon(
                  onPressed: null,
                  icon: const Icon(
                    Icons.emoji_emotions,
                    color: Color(0xFFF7B928),
                  ),
                  label: const Text('Feeling'),
                ),
              ],
            ),

            if (widget.isPickingPhoto || widget.isUploading) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
              const SizedBox(height: 4),
              Text(
                widget.isUploading
                    ? 'Menyimpan postingan...'
                    : 'Memilih foto...',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],

            if (_canPost) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1877F2),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Post'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
