
import 'dart:io';

import 'package:flutter/material.dart';
import '../models/post_model.dart';
import '../services/media_picker_service.dart';
import '../utils/theme_controller.dart';

class EditPostScreen extends StatefulWidget {
  final PostModel post;
  final String userName;
  final String? avatarUrl;
  final Future<void> Function(
    String content,
    List<Map<String, String>> existingMedia,
    List<String> newMediaPaths,
  ) onSave;

  const EditPostScreen({
    super.key,
    required this.post,
    required this.userName,
    required this.onSave,
    this.avatarUrl,
  });

  @override
  State<EditPostScreen> createState() => _EditPostScreenState();
}

class _EditPostScreenState extends State<EditPostScreen> {
  late final TextEditingController _captionController;
  late List<Map<String, String>> _existingMedia;

  final List<String> _newMedia = [];

  bool _isPickingMedia = false;
  bool _isSaving = false;

  static const List<Color> _gradientColors = [
    Color(0xFFAB1FCA),
    Color(0xFFF87572),
  ];

  bool get _canSave =>
      !_isPickingMedia &&
      !_isSaving &&
      (_captionController.text.trim().isNotEmpty ||
          _existingMedia.isNotEmpty ||
          _newMedia.isNotEmpty);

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
  void initState() {
    super.initState();

    _captionController = TextEditingController(
      text: widget.post.content,
    );

    _existingMedia = widget.post.media
        .map((item) => Map<String, String>.from(item))
        .toList();

    if (_existingMedia.isEmpty) {
      _existingMedia = widget.post.imageUrls
          .map(
            (url) => {
              'url': url,
              'type': 'image',
            },
          )
          .toList();
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickMedia() async {
    if (_isPickingMedia || _isSaving) return;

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
        final paths = pickedMedia
            .map((media) => media.path)
            .where((path) => !_newMedia.contains(path))
            .toList();

        setState(() {
          _newMedia.addAll(paths);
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

  void _removeExistingMedia(int index) {
    if (_isSaving) return;

    setState(() {
      _existingMedia.removeAt(index);
    });
  }

  void _removeNewMedia(int index) {
    if (_isSaving) return;

    setState(() {
      _newMedia.removeAt(index);
    });
  }

  Future<void> _savePost() async {
    if (!_canSave) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await widget.onSave(
        _captionController.text.trim(),
        List<Map<String, String>>.from(_existingMedia),
        List<String>.from(_newMedia),
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui postingan: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildAvatar() {
    return CircleAvatar(
      radius: 23,
      backgroundColor: _gradientColors.first,
      backgroundImage: widget.avatarUrl != null &&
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

  Widget _buildMediaItem({
    required Widget preview,
    required VoidCallback onRemove,
  }) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: preview,
        ),
        if (!_isSaving)
          Positioned(
            top: 5,
            right: 5,
            child: GestureDetector(
              onTap: onRemove,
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
  }

  Widget _buildVideoPreview() {
    return Container(
      color: Colors.black87,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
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
    );
  }

  Widget _buildMediaPreview({
    required Color textColor,
    required Color secondaryTextColor,
    required Color surfaceColor,
  }) {
    if (_existingMedia.isEmpty && _newMedia.isEmpty) {
      return const SizedBox.shrink();
    }

    final totalMedia = _existingMedia.length + _newMedia.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Media postingan',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: textColor,
              ),
            ),
            Text(
              '$totalMedia media',
              style: TextStyle(
                color: secondaryTextColor,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: totalMedia,
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemBuilder: (context, index) {
            if (index < _existingMedia.length) {
              final media = _existingMedia[index];
              final url = media['url'] ?? '';
              final isVideo = media['type'] == 'video';

              return _buildMediaItem(
                onRemove: () => _removeExistingMedia(index),
                preview: isVideo
                    ? _buildVideoPreview()
                    : Image.network(
                        url,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: surfaceColor,
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: secondaryTextColor,
                            ),
                          );
                        },
                      ),
              );
            }

            final newIndex = index - _existingMedia.length;
            final path = _newMedia[newIndex];
            final isVideo = _isVideo(path);

            return _buildMediaItem(
              onRemove: () => _removeNewMedia(newIndex),
              preview: isVideo
                  ? _buildVideoPreview()
                  : Image.file(
                      File(path),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: surfaceColor,
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: secondaryTextColor,
                          ),
                        );
                      },
                    ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildGradientButton({
    required Widget child,
    required VoidCallback? onPressed,
  }) {
    final isEnabled = onPressed != null;

    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: isEnabled
              ? const LinearGradient(
                  colors: _gradientColors,
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : null,
          color: isEnabled ? null : Colors.grey.shade600,
          borderRadius: BorderRadius.circular(8),
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white70,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: child,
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
                Theme.of(context).brightness == Brightness.dark);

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
              'Edit Post',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 19,
                color: textColor,
              ),
            ),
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
                          enabled: !_isSaving,
                          minLines: 4,
                          maxLines: null,
                          textCapitalization:
                              TextCapitalization.sentences,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: "What's on your mind?",
                            hintStyle: TextStyle(
                              color: secondaryTextColor,
                              fontSize: 18,
                            ),
                            border: InputBorder.none,
                          ),
                          style: TextStyle(
                            fontSize: 17,
                            color: textColor,
                          ),
                          cursorColor: _gradientColors.first,
                        ),
                        _buildMediaPreview(
                          textColor: textColor,
                          secondaryTextColor: secondaryTextColor,
                          surfaceColor: surfaceColor,
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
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
                          onPressed: _isSaving || _isPickingMedia
                              ? null
                              : _pickMedia,
                          icon: const Icon(
                            Icons.add_photo_alternate_outlined,
                            color: Color(0xFFAB1FCA),
                          ),
                          label: const Text(
                            'Add Photos / Videos',
                            style: TextStyle(
                              color: Color(0xFFAB1FCA),
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              vertical: 13,
                            ),
                            side: const BorderSide(
                              color: Color(0xFFAB1FCA),
                            ),
                            disabledForegroundColor:
                                const Color(0xFFAB1FCA)
                                    .withOpacity(0.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_isSaving || _isPickingMedia) ...[
                        const LinearProgressIndicator(
                          color: Color(0xFFAB1FCA),
                          backgroundColor: Color(0x33333333),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isSaving
                              ? 'Menyimpan perubahan...'
                              : 'Memilih media...',
                          style: TextStyle(
                            color: secondaryTextColor,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      _buildGradientButton(
                        onPressed: _canSave ? _savePost : null,
                        child: const Text(
                          'Save Changes',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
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
      },
    );
  }
}
