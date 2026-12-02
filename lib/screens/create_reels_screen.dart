import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/supabase_storage_service.dart';

class CreateReelScreen extends StatefulWidget {
  final String creatorId;
  final String creatorUsername;
  final String? avatarUrl;

  const CreateReelScreen({
    super.key,
    required this.creatorId,
    required this.creatorUsername,
    this.avatarUrl,
  });

  @override
  State<CreateReelScreen> createState() => _CreateReelScreenState();
}

class _CreateReelScreenState extends State<CreateReelScreen> {
  final _picker = ImagePicker();
  final _storageService = SupabaseStorageService();
  final _captionController = TextEditingController();

  File? _videoFile;
  bool _isUploading = false;

  Future<void> _pickVideo() async {
    if (_isUploading) return;
    final picked = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(seconds: 60),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _videoFile = File(picked.path);
    });
  }

  Future<void> _publishReel() async {
    if (_videoFile == null || _isUploading) return;

    setState(() => _isUploading = true);
    try {
      final videoUrl = await _storageService.uploadMedia(
        file: _videoFile!,
        folder: 'reels/${widget.creatorId}',
      );

      final docRef = await FirebaseFirestore.instance.collection('reels').add({
        'creatorId': widget.creatorId,
        'creatorUsername': widget.creatorUsername,
        'avatarUrl': widget.avatarUrl ?? '',
        'videoUrl': videoUrl,
        'caption': _captionController.text.trim(),
        'likeCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Reel berhasil diunggah!')));
      Navigator.pop(context, docRef.id);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal mengunggah reel: $e')));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Reel'),
        actions: [
          TextButton(
            onPressed: (_videoFile == null || _isUploading)
                ? null
                : _publishReel,
            child: _isUploading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    'Posting',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: _pickVideo,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 220,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _videoFile == null
                          ? Icons.video_call_outlined
                          : Icons.check_circle_outline,
                      size: 48,
                      color: _videoFile == null
                          ? Colors.grey.shade700
                          : Colors.green,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _videoFile == null
                          ? 'Ketuk untuk memilih video Reel'
                          : _videoFile!.path.split(Platform.pathSeparator).last,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _captionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Caption',
                hintText: 'Tulis keterangan untuk reel kamu...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
