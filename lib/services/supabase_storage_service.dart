import 'dart:io';
import 'dart:typed_data';
import 'package:supabase/supabase.dart';

class SupabaseStorageService {
  static const String supabaseUrl = 'https://itfytaaehjjsfuasssxc.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_iow6Ne-e-ohIZHhk0QIUbg_nnQXasz5';
  static const String bucketName = 'chat_media';

  static SupabaseClient? _client;

  /// تهيئة الاتصال بـ Supabase عند تشغيل التطبيق
  static Future<void> initialize() async {
    _client ??= SupabaseClient(supabaseUrl, supabaseAnonKey);
  }

  static SupabaseClient get client =>
      _client ??= SupabaseClient(supabaseUrl, supabaseAnonKey);

  /// رفع ملف (صوت أو فيديو) وإرجاع الرابط العام المباشر للتشغيل
  static Future<String> uploadMediaFile({
    required File file,
    required String folder,
    String? customFileName,
  }) async {
    final String originalName = file.path.split('/').last.split('\\').last;
    final String extension =
        originalName.contains('.') ? originalName.split('.').last : 'bin';
    final String fileName =
        customFileName ?? '${DateTime.now().millisecondsSinceEpoch}.$extension';
    final String storagePath = '$folder/$fileName';

    await client.storage.from(bucketName).upload(
          storagePath,
          file,
          fileOptions: const FileOptions(
            cacheControl: '3600',
            upsert: true,
          ),
        );

    return client.storage.from(bucketName).getPublicUrl(storagePath);
  }

  /// اختصار لرفع مقطع صوتي إلى مجلد audio
  static Future<String> uploadAudio(File audioFile) {
    return uploadMediaFile(file: audioFile, folder: 'audio');
  }

  /// اختصار لرفع مقطع فيديو إلى مجلد video
  static Future<String> uploadVideo(File videoFile) {
    return uploadMediaFile(file: videoFile, folder: 'video');
  }

  /// رفع بيانات ثنائية (Bytes) عند التسجيل المباشر أو الويب
  static Future<String> uploadMediaBytes({
    required Uint8List bytes,
    required String folder,
    required String fileExtension,
    String? contentType,
  }) async {
    final String fileName =
        '${DateTime.now().millisecondsSinceEpoch}.$fileExtension';
    final String storagePath = '$folder/$fileName';

    await client.storage.from(bucketName).uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            cacheControl: '3600',
            upsert: true,
            contentType: contentType,
          ),
        );

    return client.storage.from(bucketName).getPublicUrl(storagePath);
  }
}
