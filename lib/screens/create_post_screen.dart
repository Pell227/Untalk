import 'dart:io';

import 'package:flutter/material.dart';
import '../services/media_picker_service.dart';
import '../utils/theme_controller.dart';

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
  static const Color _gradientStart = Color(0xFFAB1FCA);
  static const Color _gradientEnd = Color(0xFFF87572);

  final TextEditingController _captionController =
      TextEditingController();

  final List<String> _selectedMedia = [];

  bool _isPickingMedia = false;
  bool _isUploading = false;

  bool get _canPost =>
      !_isUploading &&
      !_isPickingMedia &&
      (_captionController.text.trim().isNotEmpty ||
          _selectedMedia.isNotEmpty);

  bool _isVideo(String path) {
    final extension = path.split('.').last.toLowerCase();

    return [
      'mp4',
      'mov',
      'm4v',
      '3gp',
      'mkv',
      'webm',
      'avi',
    ].contains(extension);
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickMedia() async {
    if (_isPickingMedia || _isUploading) return;

    setState(() {
      _isPickingMedia = true;
    });

    try {
      final pickedMedia = await MediaPickerService.pickMedia(
        context,
        allowMultiple: true,
      );

      if (!mounted) return;

      if (pickedMedia.isNotEmpty) {
        final newPaths = pickedMedia
            .map((media) => media.path)
            .where((path) => !_selectedMedia.contains(path))
            .toList();

        setState(() {
          _selectedMedia.addAll(newPaths);
        });
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memilih media: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPickingMedia = false;
        });
      }
    }
  }

  void _removeMedia(int index) {
    if (_isUploading) return;

    setState(() {
      _selectedMedia.removeAt(index);
    });
  }

  Future<void> _submitPost() async {
    if (!_canPost) return;

    final content = _captionController.text.trim();
    final mediaPaths = List<String>.from(_selectedMedia);

    setState(() {
      _isUploading = true;
    });

    try {
      await widget.onPost(content, mediaPaths);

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

  Widget _buildAvatar() {
    return CircleAvatar(
      radius: 23,
      backgroundColor: _gradientStart,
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

  Widget _buildMediaPreview({
    required Color textColor,
    required Color secondaryTextColor,
    required Color surfaceColor,
  }) {
    if (_selectedMedia.isEmpty) {
      return const SizedBox.shrink();
    }

    final videoCount =
        _selectedMedia.where(_isVideo).length;

    final imageCount =
        _selectedMedia.length - videoCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Media yang dipilih',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: textColor,
              ),
            ),
            Text(
              '${_selectedMedia.length} media',
              style: TextStyle(
                color: secondaryTextColor,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '$imageCount foto · $videoCount video',
          style: TextStyle(
            color: secondaryTextColor,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _selectedMedia.length,
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemBuilder: (context, index) {
            final path = _selectedMedia[index];
            final isVideo = _isVideo(path);

            return Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: isVideo
                      ? Container(
                          color: Colors.black87,
                          child: const Column(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.play_circle_fill,
                                color: Colors.white,
                                size: 38,
                              ),
                              SizedBox(height: 5),
                              Text(
                                'VIDEO',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Image.file(
                          File(path),
                          fit: BoxFit.cover,
                          errorBuilder:
                              (context, error, stackTrace) {
                            return Container(
                              color: surfaceColor,
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: secondaryTextColor,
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
                      onTap: () => _removeMedia(index),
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

  Widget _buildPostButton() {
    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: _canPost
              ? const LinearGradient(
                  colors: [
                    _gradientStart,
                    _gradientEnd,
                  ],
                )
              : null,
          color: _canPost
              ? null
              : Colors.grey.shade600,
          borderRadius: BorderRadius.circular(8),
        ),
        child: ElevatedButton(
          onPressed: _canPost ? _submitPost : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white70,
            padding: const EdgeInsets.symmetric(
              vertical: 14,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, child) {
        final isDark = mode == ThemeMode.dark ||
            (mode == ThemeMode.system &&
                Theme.of(context).brightness ==
                    Brightness.dark);

        final backgroundColor = isDark
            ? const Color(0xFF18191A)
            : Colors.white;

        final surfaceColor = isDark
            ? const Color(0xFF242526)
            : Colors.white;

        final textColor = isDark
            ? Colors.white
            : Colors.black;

        final secondaryTextColor = isDark
            ? Colors.white70
            : Colors.grey.shade600;

        final dividerColor = isDark
            ? const Color(0xFF3A3B3C)
            : Colors.grey.shade200;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: surfaceColor,
            foregroundColor: textColor,
            elevation: 0.5,
            title: Text(
              'Create Post',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 19,
                color: textColor,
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
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _buildAvatar(),
                            const SizedBox(width: 12),
                            Text(
                              widget.userName,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: textColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _captionController,
                          enabled: !_isUploading,
                          minLines: 4,
                          maxLines: null,
                          textCapitalization:
                              TextCapitalization.sentences,
                          onChanged: (_) => setState(() {}),
                          style: TextStyle(
                            fontSize: 17,
                            color: textColor,
                          ),
                          cursorColor: _gradientStart,
                          decoration: InputDecoration(
                            hintText: "What's on your mind?",
                            hintStyle: TextStyle(
                              color: secondaryTextColor,
                              fontSize: 18,
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                        _buildMediaPreview(
                          textColor: textColor,
                          secondaryTextColor:
                              secondaryTextColor,
                          surfaceColor: surfaceColor,
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    16,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    border: Border(
                      top: BorderSide(
                        color: dividerColor,
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed:
                              _isUploading || _isPickingMedia
                                  ? null
                                  : _pickMedia,
                          icon: const Icon(
                            Icons.add_photo_alternate_outlined,
                            color: _gradientStart,
                          ),
                          label: const Text(
                            'Add Photos / Videos',
                            style: TextStyle(
                              color: _gradientStart,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding:
                                const EdgeInsets.symmetric(
                              vertical: 13,
                            ),
                            side: const BorderSide(
                              color: _gradientStart,
                            ),
                            disabledForegroundColor:
                                _gradientStart.withOpacity(0.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_isUploading || _isPickingMedia) ...[
                        const LinearProgressIndicator(
                          color: _gradientStart,
                          backgroundColor:
                              Color(0x33333333),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isUploading
                              ? 'Mengunggah postingan...'
                              : 'Memilih media...',
                          style: TextStyle(
                            color: secondaryTextColor,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      _buildPostButton(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
