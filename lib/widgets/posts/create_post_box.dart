
import 'dart:io';

import 'package:flutter/material.dart';

class CreatePostBox extends StatefulWidget {
  final String userName;
  final String? avatarUrl;

  final Future<void> Function(
    String content,
    List<String> imagePaths,
  ) onPost;

  final VoidCallback? onPhotoTap;
  final bool isPickingPhoto;
  final bool isUploading;
  final List<String> selectedImagePaths;
  final ValueChanged<int>? onRemovePhoto;

  const CreatePostBox({
    super.key,
    required this.userName,
    required this.onPost,
    this.avatarUrl,
    this.onPhotoTap,
    this.isPickingPhoto = false,
    this.isUploading = false,
    this.selectedImagePaths = const [],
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
          widget.selectedImagePaths.isNotEmpty);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_canPost) return;

    final content = _controller.text.trim();
    final imagePaths = List<String>.from(widget.selectedImagePaths);

    try {
      await widget.onPost(content, imagePaths);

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

                // Kolom caption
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

                const SizedBox(width: 4),

                // Tombol Photo di samping caption
                IconButton(
                  onPressed:
                      widget.isPickingPhoto || widget.isUploading
                          ? null
                          : widget.onPhotoTap,
                  tooltip: 'Pilih foto',
                  icon: Icon(
                    Icons.photo_library_outlined,
                    color: Colors.grey.shade600,
                    size: 27,
                  ),
                ),
              ],
            ),

            // Preview beberapa foto
            if (widget.selectedImagePaths.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(
                  widget.selectedImagePaths.length,
                  (index) {
                    final imagePath =
                        widget.selectedImagePaths[index];

                    return SizedBox(
                      width: 105,
                      height: 105,
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(imagePath),
                              width: 105,
                              height: 105,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (context, error, stackTrace) {
                                return Container(
                                  width: 105,
                                  height: 105,
                                  color: Colors.grey.shade200,
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.broken_image,
                                    color: Colors.grey,
                                  ),
                                );
                              },
                            ),
                          ),
                          Positioned(
                            top: 2,
                            right: 2,
                            child: GestureDetector(
                              onTap: widget.isUploading
                                  ? null
                                  : () => widget.onRemovePhoto
                                      ?.call(index),
                              child: const CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.black54,
                                child: Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.selectedImagePaths.length} foto dipilih',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],

            // Loading indicator
            if (widget.isPickingPhoto || widget.isUploading) ...[
              const SizedBox(height: 12),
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

            // Tombol Post
            if (_canPost) ...[
              const SizedBox(height: 12),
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
