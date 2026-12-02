import 'dart:io';
import 'dart:math';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseStorageService {
  final SupabaseClient _client = Supabase.instance.client;

  String get _defaultBucket =>
      dotenv.env['SUPABASE_BUCKET'] ?? 'untalk';

  Future<String> uploadImage({
    required File file,
    required String folder,
    String? bucket,
  }) {
    return uploadMedia(
      file: file,
      folder: folder,
      bucket: bucket,
    );
  }

  Future<String> uploadVideo({
    required File file,
    required String folder,
    String? bucket,
  }) {
    return uploadMedia(
      file: file,
      folder: folder,
      bucket: bucket,
    );
  }

  Future<String> uploadMedia({
    required File file,
    required String folder,
    String? bucket,
  }) async {
    if (!await file.exists()) {
      throw Exception('File tidak ditemukan: ${file.path}');
    }

    final targetBucket =
        (bucket == null || bucket.trim().isEmpty)
            ? _defaultBucket
            : bucket.trim();

    final fileName = file.path.split(RegExp(r'[/\\]')).last;

    final extension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';

    if (extension.isEmpty) {
      throw Exception('File tidak memiliki ekstensi.');
    }

    final contentType = _getContentType(extension);

    final uniqueName =
        '${DateTime.now().millisecondsSinceEpoch}_'
        '${Random.secure().nextInt(999999)}.$extension';

    final cleanFolder = folder
        .replaceAll(RegExp(r'^/+|/+$'), '');

    final storagePath = '$cleanFolder/$uniqueName';

    await _client.storage
        .from(targetBucket)
        .upload(
          storagePath,
          file,
          fileOptions: FileOptions(
            upsert: false,
            contentType: contentType,
          ),
        );

    return _client.storage
        .from(targetBucket)
        .getPublicUrl(storagePath);
  }

  Future<void> deleteMediaFromUrl(String publicUrl) async {
    final url = Uri.tryParse(publicUrl);
    final supabaseUrl = dotenv.env['SUPABASE_URL'];

    if (url == null || supabaseUrl == null || supabaseUrl.isEmpty) {
      throw Exception('URL media atau konfigurasi Supabase tidak valid.');
    }

    final baseUrl = Uri.tryParse(supabaseUrl);

    if (baseUrl == null ||
        url.scheme != baseUrl.scheme ||
        url.host != baseUrl.host ||
        url.port != baseUrl.port) {
      throw Exception('URL media bukan berasal dari Supabase project ini.');
    }

    final segments = url.pathSegments;
    final storageIndex = segments.indexOf('storage');

    if (storageIndex < 0 ||
        segments.length <= storageIndex + 5 ||
        segments[storageIndex + 1] != 'v1' ||
        segments[storageIndex + 2] != 'object' ||
        segments[storageIndex + 3] != 'public') {
      throw Exception('Format URL media Supabase tidak valid.');
    }

    final bucket = segments[storageIndex + 4];
    final expectedBucket = _defaultBucket;

    if (bucket != expectedBucket) {
      throw Exception('Bucket media tidak sesuai.');
    }

    final storagePath = segments
        .skip(storageIndex + 5)
        .join('/');

    if (storagePath.isEmpty) {
      throw Exception('Lokasi file media tidak ditemukan.');
    }

    await _client.storage
        .from(bucket)
        .remove([storagePath]);
  }

  Future<void> deleteMultipleMedia(List<String> publicUrls) async {
    for (final url in publicUrls) {
      if (url.trim().isEmpty) continue;
      await deleteMediaFromUrl(url);
    }
  }

  String _getContentType(String extension) {
    const mimeTypes = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
      'gif': 'image/gif',
      'heic': 'image/heic',
      'heif': 'image/heif',
      'mp4': 'video/mp4',
      'mov': 'video/quicktime',
      'm4v': 'video/x-m4v',
      'webm': 'video/webm',
      '3gp': 'video/3gpp',
      'avi': 'video/x-msvideo',
    };

    final contentType = mimeTypes[extension];

    if (contentType == null) {
      throw Exception(
        'Format file .$extension belum didukung.',
      );
    }

    return contentType;
  }
}
