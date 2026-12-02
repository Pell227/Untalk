import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class CreatePostScreen extends StatefulWidget {
  final String userName;
  final String? avatarUrl;

  final Future<void> Function(
    String content,
    List<String> imagePaths,
  ) onPost;

  const CreatePostScreen({
    super.key,
    required this.userName,
    required this.onPost,
    this.avatarUrl,
  });

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _captionController =
      TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();

  final List<String> _selectedImages = [];

  bool _isPickingPhoto = false;
  bool _isUploading = false;

  bool get _canPost =>
      !_isUploading &&
      !_isPickingPhoto &&
      (_captionController.text.trim().isNotEmpty ||
          _selectedImages.isNotEmpty);

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  // Memilih beberapa foto dari galeri.
  Future<void> _pickImages() async {
    if (_isPickingPhoto || _isUploading) return;

    setState(() {
      _isPickingPhoto = true;
    });

    try {
      final List<XFile> pickedImages =
          await _imagePicker.pickMultiImage(
        imageQuality: 85,
      );

      if (!mounted) return;

      if (pickedImages.isNotEmpty) {
        final newPaths = pickedImages
            .map((image) => image.path)
            .where((path) => !_selectedImages.contains(path))
            .toList();

        setState(() {
          _selectedImages.addAll(newPaths);
        });
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memilih foto: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPickingPhoto = false;
        });
      }
    }
  }

  // Menghapus foto yang dipilih.
  void _removeImage(int index) {
    if (_isUploading) return;

    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  // Mengirim postingan ke HomeScreen.
  Future<void> _submitPost() async {
    if (!_canPost) return;

    final content = _captionController.text.trim();
    final imagePaths = List<String>.from(_selectedImages);

    setState(() {
      _isUploading = true;
    });

    try {
      await widget.onPost(content, imagePaths);

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuat postingan: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  // Avatar pengguna.
  Widget _buildAvatar() {
    return CircleAvatar(
      radius: 23,
      backgroundColor: const Color(0xFF1877F2),
      backgroundImage:
          widget.avatarUrl != null &&
                  widget.avatarUrl!.isNotEmpty
              ? NetworkImage(widget.avatarUrl!)
              : null,
      child: widget.avatarUrl == null ||
              widget.avatarUrl!.isEmpty
          ? Text(
              widget.userName.isEmpty
                  ? 'U'
                  : widget.userName[0].toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            )
          : null,
    );
  }

  // Preview foto yang dipilih.
  Widget _buildImagePreview() {
    if (_selectedImages.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Foto yang dipilih',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            Text(
              '${_selectedImages.length} foto',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _selectedImages.length,
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemBuilder: (context, index) {
            return Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(
                    File(_selectedImages[index]),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey.shade200,
                        child: const Icon(
                          Icons.broken_image_outlined,
                        ),
                      );
                    },
                  ),
                ),

                if (!_isUploading)
                  Positioned(
                    top: 5,
                    right: 5,
                    child: GestureDetector(
                      onTap: () => _removeImage(index),
                      child: const CircleAvatar(
                        radius: 13,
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
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        title: const Text(
          'Create Post',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
        centerTitle: false,
      ),

      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Informasi pengguna.
                    Row(
                      children: [
                        _buildAvatar(),
                        const SizedBox(width: 12),
                        Text(
                          widget.userName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Caption.
                    TextField(
                      controller: _captionController,
                      enabled: !_isUploading,
                      minLines: 4,
                      maxLines: null,
                      textCapitalization:
                          TextCapitalization.sentences,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: "What's on your mind?",
                        hintStyle: TextStyle(
                          color: Colors.grey,
                          fontSize: 18,
                        ),
                        border: InputBorder.none,
                      ),
                      style: const TextStyle(
                        fontSize: 17,
                      ),
                    ),

                    // Preview foto.
                    _buildImagePreview(),
                  ],
                ),
              ),
            ),

            // Bagian bawah halaman.
            Container(
              padding: const EdgeInsets.fromLTRB(
                16,
                12,
                16,
                16,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(
                    color: Colors.grey.shade200,
                  ),
                ),
              ),
              child: Column(
                children: [
                  // Tombol tambah foto.
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed:
                          _isUploading || _isPickingPhoto
                              ? null
                              : _pickImages,
                      icon: const Icon(
                        Icons.photo_library_outlined,
                        color: Color(0xFF1877F2),
                      ),
                      label: const Text(
                        'Add Photos',
                        style: TextStyle(
                          color: Color(0xFF1877F2),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          vertical: 13,
                        ),
                        side: BorderSide(
                          color: Colors.grey.shade300,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Progress upload.
                  if (_isUploading || _isPickingPhoto) ...[
                    const LinearProgressIndicator(
                      color: Color(0xFF1877F2),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isUploading
                          ? 'Mengunggah postingan...'
                          : 'Memilih foto...',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Tombol Post.
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                          _canPost ? _submitPost : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            const Color(0xFF1877F2),
                        disabledBackgroundColor:
                            Colors.grey.shade300,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Post',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
