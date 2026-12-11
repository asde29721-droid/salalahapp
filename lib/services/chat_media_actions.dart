import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/message_model.dart';
import '../widgets/chat/media_preview_screen.dart';
import 'chat_service.dart';
import 'document_scanner_service.dart';
import 'supabase_storage_service.dart';
import 'voice_recorder_service.dart';

class ChatMediaActions {
  final ChatService chatService;
  final ImagePicker picker;

  ChatMediaActions({
    required this.chatService,
    ImagePicker? picker,
  }) : picker = picker ?? ImagePicker();

  static const Color _surfaceDark = Color(0xFF141F26);
  static const Color _waGreenBright = Color(0xFF25D366);

  String _formatLabel(String placeholder, MediaPreviewResult preview) {
    if (preview.caption.isNotEmpty) {
      return preview.isHd ? '[HD] ${preview.caption}' : preview.caption;
    }
    return preview.isHd ? '$placeholder (HD)' : placeholder;
  }

  Future<void> uploadAndSend({
    required User currentUser,
    required String receiverId,
    required String receiverEmail,
    required File file,
    required String folder,
    required String type,
    required String label,
    required String errorText,
    required MessageModel? replyingTo,
    required VoidCallback onClearReply,
    required ValueChanged<bool> onSendingChanged,
    required ValueChanged<String> onNotice,
  }) async {
    onSendingChanged(true);
    onClearReply();
    try {
      final url = await SupabaseStorageService.uploadMediaFile(
        file: file,
        folder: folder,
      );
      await chatService.sendTextMessage(
        senderId: currentUser.uid,
        senderEmail: currentUser.email ?? '',
        receiverId: receiverId,
        receiverEmail: receiverEmail,
        message: label,
        type: type,
        mediaUrl: url,
        replyToId: replyingTo?.id,
        replyToText: replyingTo?.message,
        replyToSender: replyingTo == null
            ? null
            : (replyingTo.senderId == currentUser.uid ? 'أنت' : receiverEmail),
      );
    } on StorageValidationException catch (e) {
      onNotice(e.message);
    } catch (_) {
      onNotice(errorText);
    } finally {
      onSendingChanged(false);
    }
  }

  Future<void> pickAndSendImage({
    required BuildContext context,
    required User currentUser,
    required String receiverId,
    required String receiverEmail,
    required ImageSource source,
    required MessageModel? replyingTo,
    required VoidCallback onClearReply,
    required ValueChanged<bool> onSendingChanged,
    required ValueChanged<String> onNotice,
  }) async {
    final picked = await picker.pickImage(source: source, imageQuality: 92);
    if (picked == null || !context.mounted) return;

    final preview = await Navigator.push<MediaPreviewResult>(
      context,
      MaterialPageRoute(
        builder: (_) => MediaPreviewScreen(
          file: File(picked.path),
          isVideo: false,
          receiverEmail: receiverEmail,
        ),
      ),
    );
    if (preview == null) return;

    await uploadAndSend(
      currentUser: currentUser,
      receiverId: receiverId,
      receiverEmail: receiverEmail,
      file: preview.file,
      folder: 'images',
      type: 'image',
      label: _formatLabel('📷 صورة', preview),
      errorText: 'تعذر رفع الصورة، تحقق من الاتصال',
      replyingTo: replyingTo,
      onClearReply: onClearReply,
      onSendingChanged: onSendingChanged,
      onNotice: onNotice,
    );
  }

  Future<void> pickAndSendAlbum({
    required BuildContext context,
    required User currentUser,
    required String receiverId,
    required String receiverEmail,
    required MessageModel? replyingTo,
    required VoidCallback onClearReply,
    required ValueChanged<bool> onSendingChanged,
    required ValueChanged<String> onNotice,
  }) async {
    final pickedList = await picker.pickMultiImage(imageQuality: 85);
    if (pickedList.isEmpty || !context.mounted) return;

    if (pickedList.length == 1) {
      final preview = await Navigator.push<MediaPreviewResult>(
        context,
        MaterialPageRoute(
          builder: (_) => MediaPreviewScreen(
            file: File(pickedList.first.path),
            isVideo: false,
            receiverEmail: receiverEmail,
          ),
        ),
      );
      if (preview == null) return;
      await uploadAndSend(
        currentUser: currentUser,
        receiverId: receiverId,
        receiverEmail: receiverEmail,
        file: preview.file,
        folder: 'images',
        type: 'image',
        label: _formatLabel('📷 صورة', preview),
        errorText: 'تعذر رفع الصورة، تحقق من الاتصال',
        replyingTo: replyingTo,
        onClearReply: onClearReply,
        onSendingChanged: onSendingChanged,
        onNotice: onNotice,
      );
      return;
    }

    final limited = pickedList.take(10).toList();
    onSendingChanged(true);
    onClearReply();
    try {
      final urls = <String>[];
      for (final xfile in limited) {
        final url = await SupabaseStorageService.uploadMediaFile(
          file: File(xfile.path),
          folder: 'images',
        );
        urls.add(url);
      }
      await chatService.sendTextMessage(
        senderId: currentUser.uid,
        senderEmail: currentUser.email ?? '',
        receiverId: receiverId,
        receiverEmail: receiverEmail,
        message: '🖼️ ألبوم (${urls.length} صور)',
        type: 'album',
        mediaUrl: jsonEncode(urls),
        replyToId: replyingTo?.id,
        replyToText: replyingTo?.message,
        replyToSender: replyingTo == null
            ? null
            : (replyingTo.senderId == currentUser.uid ? 'أنت' : receiverEmail),
      );
    } on StorageValidationException catch (e) {
      onNotice(e.message);
    } catch (_) {
      onNotice('تعذر رفع ألبوم الصور، تحقق من الاتصال');
    } finally {
      onSendingChanged(false);
    }
  }

  Future<void> pickAndSendVideo({
    required BuildContext context,
    required User currentUser,
    required String receiverId,
    required String receiverEmail,
    required MessageModel? replyingTo,
    required VoidCallback onClearReply,
    required ValueChanged<bool> onSendingChanged,
    required ValueChanged<String> onNotice,
  }) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: _surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.video_library_rounded,
                  color: _waGreenBright,
                ),
                title: const Text(
                  'فيديو من المعرض',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(
                  Icons.videocam_rounded,
                  color: _waGreenBright,
                ),
                title: const Text(
                  'تصوير فيديو بالكاميرا',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !context.mounted) return;

    final picked = await picker.pickVideo(
      source: source,
      maxDuration: const Duration(minutes: 5),
    );
    if (picked == null || !context.mounted) return;

    final preview = await Navigator.push<MediaPreviewResult>(
      context,
      MaterialPageRoute(
        builder: (_) => MediaPreviewScreen(
          file: File(picked.path),
          isVideo: true,
          receiverEmail: receiverEmail,
        ),
      ),
    );
    if (preview == null) return;

    await uploadAndSend(
      currentUser: currentUser,
      receiverId: receiverId,
      receiverEmail: receiverEmail,
      file: preview.file,
      folder: 'video',
      type: 'video',
      label: _formatLabel('🎥 فيديو', preview),
      errorText: 'تعذر رفع الفيديو، تحقق من الاتصال',
      replyingTo: replyingTo,
      onClearReply: onClearReply,
      onSendingChanged: onSendingChanged,
      onNotice: onNotice,
    );
  }

  Future<void> recordAndSendVideoNote({
    required User currentUser,
    required String receiverId,
    required String receiverEmail,
    required MessageModel? replyingTo,
    required VoidCallback onClearReply,
    required ValueChanged<bool> onSendingChanged,
    required ValueChanged<String> onNotice,
  }) async {
    final picked = await picker.pickVideo(
      source: ImageSource.camera,
      maxDuration: const Duration(seconds: 60),
      preferredCameraDevice: CameraDevice.front,
    );
    if (picked == null) return;

    await uploadAndSend(
      currentUser: currentUser,
      receiverId: receiverId,
      receiverEmail: receiverEmail,
      file: File(picked.path),
      folder: 'video',
      type: 'video_note',
      label: '🎥 رسالة مرئية',
      errorText: 'تعذر إرسال الرسالة المرئية، تحقق من الاتصال',
      replyingTo: replyingTo,
      onClearReply: onClearReply,
      onSendingChanged: onSendingChanged,
      onNotice: onNotice,
    );
  }

  Future<void> scanAndSendPdf({
    required BuildContext context,
    required User currentUser,
    required String receiverId,
    required String receiverEmail,
    required MessageModel? replyingTo,
    required VoidCallback onClearReply,
    required ValueChanged<bool> onSendingChanged,
    required ValueChanged<String> onNotice,
  }) async {
    final pages = <File>[];
    var addMore = true;

    while (addMore && context.mounted) {
      final shot = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (shot == null) break;
      pages.add(File(shot.path));
      if (!context.mounted) break;

      final choice = await showDialog<bool>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: _surfaceDark,
            title: const Text(
              'ماسح المستندات (PDF)',
              style: TextStyle(color: Colors.white),
            ),
            content: Text(
              'تم مسح ${pages.length} صفحة. هل تريد إضافة صفحة أخرى أم تحويلها إلى PDF وإرسالها؟',
              style: const TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('إضافة صفحة'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text(
                  'تحويل وإرسال PDF',
                  style: TextStyle(color: _waGreenBright),
                ),
              ),
            ],
          ),
        ),
      );
      addMore = choice == true;
    }

    if (pages.isEmpty) return;

    onSendingChanged(true);
    try {
      final pdfFile = await DocumentScannerService.createPdfFromImages(pages);
      final name = pdfFile.path.split('/').last;
      await uploadAndSend(
        currentUser: currentUser,
        receiverId: receiverId,
        receiverEmail: receiverEmail,
        file: pdfFile,
        folder: 'documents',
        type: 'file',
        label: name,
        errorText: 'تعذر رفع المستند الممسوح، تحقق من الاتصال',
        replyingTo: replyingTo,
        onClearReply: onClearReply,
        onSendingChanged: onSendingChanged,
        onNotice: onNotice,
      );
    } catch (_) {
      onSendingChanged(false);
      onNotice('تعذر إنشاء ملف PDF للمستند');
    }
  }

  Future<void> pickAndSendFile({
    required User currentUser,
    required String receiverId,
    required String receiverEmail,
    required MessageModel? replyingTo,
    required VoidCallback onClearReply,
    required ValueChanged<bool> onSendingChanged,
    required ValueChanged<String> onNotice,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'txt'],
    );
    final path = result?.files.single.path;
    if (path == null) return;

    await uploadAndSend(
      currentUser: currentUser,
      receiverId: receiverId,
      receiverEmail: receiverEmail,
      file: File(path),
      folder: 'documents',
      type: 'file',
      label: result!.files.single.name,
      errorText: 'تعذر رفع المستند، تحقق من الاتصال',
      replyingTo: replyingTo,
      onClearReply: onClearReply,
      onSendingChanged: onSendingChanged,
      onNotice: onNotice,
    );
  }

  Future<void> pickAndSendAudio({
    required User currentUser,
    required String receiverId,
    required String receiverEmail,
    required MessageModel? replyingTo,
    required VoidCallback onClearReply,
    required ValueChanged<bool> onSendingChanged,
    required ValueChanged<String> onNotice,
  }) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    final path = result?.files.single.path;
    if (path == null) return;

    await uploadAndSend(
      currentUser: currentUser,
      receiverId: receiverId,
      receiverEmail: receiverEmail,
      file: File(path),
      folder: 'audio',
      type: 'audio',
      label: result!.files.single.name,
      errorText: 'تعذر رفع المقطع الصوتي، تحقق من الاتصال',
      replyingTo: replyingTo,
      onClearReply: onClearReply,
      onSendingChanged: onSendingChanged,
      onNotice: onNotice,
    );
  }

  Future<void> sendVoiceRecording({
    required User currentUser,
    required String receiverId,
    required String receiverEmail,
    required VoiceRecordingResult result,
    required MessageModel? replyingTo,
    required VoidCallback onClearReply,
    required ValueChanged<bool> onSendingChanged,
    required ValueChanged<String> onNotice,
  }) async {
    await uploadAndSend(
      currentUser: currentUser,
      receiverId: receiverId,
      receiverEmail: receiverEmail,
      file: result.file,
      folder: 'audio',
      type: 'audio',
      label: '🎤 رسالة صوتية (${result.durationLabel})',
      errorText: 'تعذر إرسال الرسالة الصوتية، تحقق من الاتصال',
      replyingTo: replyingTo,
      onClearReply: onClearReply,
      onSendingChanged: onSendingChanged,
      onNotice: onNotice,
    );
  }
}
