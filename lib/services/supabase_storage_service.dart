import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseStorageService {
  final SupabaseClient _client = Supabase.instance.client;

  String get _defaultBucket => dotenv.env['SUPABASE_BUCKET'] ?? 'untalk';

  Future<String> uploadImage({
    required File file,
    required String folder,
    String? bucket,
  }) async {
    final targetBucket = (bucket == null || bucket.trim().isEmpty)
        ? _defaultBucket
        : bucket.trim();

    final rawExt = file.path.split('.').last.toLowerCase();
    final ext = (rawExt.isEmpty || rawExt == file.path.toLowerCase())
        ? 'jpg'
        : rawExt;
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.$ext';
    final storagePath = '$folder/$fileName';

    await _client.storage
        .from(targetBucket)
        .upload(
          storagePath,
          file,
          fileOptions: const FileOptions(upsert: false),
        );

    return _client.storage.from(targetBucket).getPublicUrl(storagePath);
  }
}
