import 'dart:io';
import 'dart:typed_data';
import 'package:supabase/supabase.dart';

class StorageValidationException implements Exception {
  final String message;
  const StorageValidationException(this.message);

  @override
  String toString() => message;
}

class SupabaseStorageService {
  static const String supabaseUrl = 'https://itfytaaehjjsfuasssxc.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_iow6Ne-e-ohIZHhk0QIUbg_nnQXasz5';
  static const String bucketName = 'chat_media';

  static const int maxImageBytes = 15 * 1024 * 1024;
  static const int maxAudioBytes = 15 * 1024 * 1024;
  static const int maxDocumentBytes = 25 * 1024 * 1024;
  static const int maxVideoBytes = 50 * 1024 * 1024;

  static SupabaseClient? _client;

  static Future<void> initialize() async {
    _client ??= SupabaseClient(supabaseUrl, supabaseAnonKey);
  }

  static SupabaseClient get client =>
      _client ??= SupabaseClient(supabaseUrl, supabaseAnonKey);

  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }

  static int _maxBytesForFolder(String folder) {
    switch (folder) {
      case 'images':
        return maxImageBytes;
      case 'audio':
        return maxAudioBytes;
      case 'video':
        return maxVideoBytes;
      default:
        return maxDocumentBytes;
    }
  }

  static String? _detectContentType(String ext) {
    switch (ext.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'm4a':
        return 'audio/mp4';
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'pdf':
        return 'application/pdf';
      default:
        return null;
    }
  }

  static Future<void> validateFileSize(
    File file, {
    required String folder,
  }) async {
    final size = await file.length();
    final maxAllowed = _maxBytesForFolder(folder);
    if (size > maxAllowed) {
      throw StorageValidationException(
        'حجم الملف (${formatFileSize(size)}) يتجاوز الحد الأقصى المسموح (${formatFileSize(maxAllowed)})',
      );
    }
  }

  static Future<String> uploadMediaFile({
    required File file,
    required String folder,
    String? customFileName,
  }) async {
    await validateFileSize(file, folder: folder);

    final originalName = file.path.split('/').last.split('\\').last;
    final extension = originalName.contains('.')
        ? originalName.split('.').last.toLowerCase()
        : 'bin';
    final fileName =
        customFileName ?? '${DateTime.now().millisecondsSinceEpoch}.$extension';
    final storagePath = '$folder/$fileName';

    await client.storage.from(bucketName).upload(
          storagePath,
          file,
          fileOptions: FileOptions(
            cacheControl: '3600',
            upsert: true,
            contentType: _detectContentType(extension),
          ),
        );

    return client.storage.from(bucketName).getPublicUrl(storagePath);
  }

  static Future<String> uploadAudio(File audioFile) {
    return uploadMediaFile(file: audioFile, folder: 'audio');
  }

  static Future<String> uploadVideo(File videoFile) {
    return uploadMediaFile(file: videoFile, folder: 'video');
  }

  static Future<String> uploadMediaBytes({
    required Uint8List bytes,
    required String folder,
    required String fileExtension,
    String? contentType,
  }) async {
    final maxAllowed = _maxBytesForFolder(folder);
    if (bytes.length > maxAllowed) {
      throw StorageValidationException(
        'حجم الملف يتجاوز الحد الأقصى المسموح (${formatFileSize(maxAllowed)})',
      );
    }

    final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExtension';
    final storagePath = '$folder/$fileName';

    await client.storage.from(bucketName).uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            cacheControl: '3600',
            upsert: true,
            contentType: contentType ?? _detectContentType(fileExtension),
          ),
        );

    return client.storage.from(bucketName).getPublicUrl(storagePath);
  }
}
