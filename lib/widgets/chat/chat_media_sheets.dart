import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/salalah_theme.dart';
import '../../models/message_model.dart';
import '../../services/chat_media_actions.dart';
import 'chat_room_dialogs.dart';

void showChatGalleryOptionsSheet({
  required BuildContext context,
  required ChatMediaActions mediaActions,
  required User currentUser,
  required String receiverId,
  required String receiverEmail,
  required MessageModel? replyingTo,
  required VoidCallback onClearReply,
  required ValueChanged<bool> onSendingChanged,
  required ValueChanged<String> onNotice,
}) {
  showChatSubOptionsSheet(
    context: context,
    items: [
      ListTile(
        leading:
            const Icon(Icons.photo_rounded, color: SalalahTheme.waGreenBright),
        title: const Text('صورة', style: TextStyle(color: Colors.white)),
        onTap: () {
          Navigator.pop(context);
          mediaActions.pickAndSendImage(
            context: context,
            currentUser: currentUser,
            receiverId: receiverId,
            receiverEmail: receiverEmail,
            source: ImageSource.gallery,
            replyingTo: replyingTo,
            onClearReply: onClearReply,
            onSendingChanged: onSendingChanged,
            onNotice: onNotice,
          );
        },
      ),
      ListTile(
        leading:
            const Icon(Icons.collections_rounded, color: SalalahTheme.gold),
        title: const Text('ألبوم صور', style: TextStyle(color: Colors.white)),
        onTap: () {
          Navigator.pop(context);
          mediaActions.pickAndSendAlbum(
            context: context,
            currentUser: currentUser,
            receiverId: receiverId,
            receiverEmail: receiverEmail,
            replyingTo: replyingTo,
            onClearReply: onClearReply,
            onSendingChanged: onSendingChanged,
            onNotice: onNotice,
          );
        },
      ),
      ListTile(
        leading: const Icon(
          Icons.video_library_rounded,
          color: SalalahTheme.waGreenBright,
        ),
        title: const Text('فيديو', style: TextStyle(color: Colors.white)),
        onTap: () {
          Navigator.pop(context);
          mediaActions.pickAndSendVideo(
            context: context,
            currentUser: currentUser,
            receiverId: receiverId,
            receiverEmail: receiverEmail,
            replyingTo: replyingTo,
            onClearReply: onClearReply,
            onSendingChanged: onSendingChanged,
            onNotice: onNotice,
          );
        },
      ),
    ],
  );
}

void showChatDocumentOptionsSheet({
  required BuildContext context,
  required ChatMediaActions mediaActions,
  required User currentUser,
  required String receiverId,
  required String receiverEmail,
  required MessageModel? replyingTo,
  required VoidCallback onClearReply,
  required ValueChanged<bool> onSendingChanged,
  required ValueChanged<String> onNotice,
}) {
  showChatSubOptionsSheet(
    context: context,
    items: [
      ListTile(
        leading: const Icon(
          Icons.insert_drive_file_rounded,
          color: SalalahTheme.waGreenBright,
        ),
        title:
            const Text('اختيار مستند', style: TextStyle(color: Colors.white)),
        onTap: () {
          Navigator.pop(context);
          mediaActions.pickAndSendFile(
            currentUser: currentUser,
            receiverId: receiverId,
            receiverEmail: receiverEmail,
            replyingTo: replyingTo,
            onClearReply: onClearReply,
            onSendingChanged: onSendingChanged,
            onNotice: onNotice,
          );
        },
      ),
      ListTile(
        leading: const Icon(
          Icons.document_scanner_rounded,
          color: SalalahTheme.gold,
        ),
        title: const Text(
          'مسح مستند ضوئياً (PDF)',
          style: TextStyle(color: Colors.white),
        ),
        onTap: () {
          Navigator.pop(context);
          mediaActions.scanAndSendPdf(
            context: context,
            currentUser: currentUser,
            receiverId: receiverId,
            receiverEmail: receiverEmail,
            replyingTo: replyingTo,
            onClearReply: onClearReply,
            onSendingChanged: onSendingChanged,
            onNotice: onNotice,
          );
        },
      ),
    ],
  );
}
