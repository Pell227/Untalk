import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class MediaPickerService {
  static final ImagePicker _picker = ImagePicker();

  static Future<List<XFile>> pickMedia(
    BuildContext context, {
    bool allowMultiple = true,
  }) async {
    final source = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Pilih Sumber Media',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Kamera'),
                  subtitle: const Text('Ambil foto atau rekam video'),
                  onTap: () => Navigator.pop(sheetContext, 'camera'),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Galeri'),
                  subtitle: const Text('Pilih foto atau video'),
                  onTap: () => Navigator.pop(sheetContext, 'gallery'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null || !context.mounted) return [];

    if (source == 'gallery') {
      if (allowMultiple) {
        return await _picker.pickMultipleMedia(
          imageQuality: 85,
        );
      }

      final media = await _picker.pickMedia(
        imageQuality: 85,
      );

      return media == null ? [] : [media];
    }

    final cameraType = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Gunakan Kamera Untuk',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Ambil Foto'),
                  onTap: () => Navigator.pop(sheetContext, 'photo'),
                ),
                ListTile(
                  leading: const Icon(Icons.videocam_outlined),
                  title: const Text('Rekam Video'),
                  onTap: () => Navigator.pop(sheetContext, 'video'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (cameraType == null) return [];

    if (cameraType == 'photo') {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      return photo == null ? [] : [photo];
    }

    final video = await _picker.pickVideo(
      source: ImageSource.camera,
    );

    return video == null ? [] : [video];
  }
}
