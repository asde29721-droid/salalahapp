import 'package:flutter/material.dart';
import '../../models/message_model.dart';

class ChatReplyBanner extends StatelessWidget {
  final MessageModel? replyingTo;
  final String currentUid;
  final String receiverEmail;
  final VoidCallback onCancel;

  const ChatReplyBanner({
    super.key,
    required this.replyingTo,
    required this.currentUid,
    required this.receiverEmail,
    required this.onCancel,
  });

  static const Color _surfaceDark = Color(0xFF141F26);
  static const Color _gold = Color(0xFFD4AF37);

  @override
  Widget build(BuildContext context) {
    final reply = replyingTo;
    if (reply == null) return const SizedBox.shrink();
    final senderLabel = reply.senderId == currentUid ? 'أنت' : receiverEmail;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 4, 10, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _surfaceDark,
        borderRadius: BorderRadius.circular(12),
        border: const Border(right: BorderSide(color: _gold, width: 3.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  senderLabel,
                  style: const TextStyle(
                    color: _gold,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  reply.message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white54, size: 18),
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}

void showChatAttachmentMenu({
  required BuildContext context,
  required VoidCallback onGalleryTap,
  required VoidCallback onAlbumTap,
  required VoidCallback onCameraTap,
  required VoidCallback onVideoTap,
  required VoidCallback onVideoNoteTap,
  required VoidCallback onScanDocumentTap,
  required VoidCallback onDocumentTap,
  required VoidCallback onAudioTap,
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF141F26),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
            child: Wrap(
              spacing: 18,
              runSpacing: 18,
              alignment: WrapAlignment.center,
              children: [
                _attachOption(
                  icon: Icons.photo_library_rounded,
                  label: 'المعرض',
                  color: const Color(0xFFAC44CF),
                  onTap: () {
                    Navigator.pop(ctx);
                    onGalleryTap();
                  },
                ),
                _attachOption(
                  icon: Icons.collections_rounded,
                  label: 'ألبوم صور',
                  color: const Color(0xFF009688),
                  onTap: () {
                    Navigator.pop(ctx);
                    onAlbumTap();
                  },
                ),
                _attachOption(
                  icon: Icons.camera_alt_rounded,
                  label: 'الكاميرا',
                  color: const Color(0xFFD3396D),
                  onTap: () {
                    Navigator.pop(ctx);
                    onCameraTap();
                  },
                ),
                _attachOption(
                  icon: Icons.videocam_rounded,
                  label: 'فيديو',
                  color: const Color(0xFF00A884),
                  onTap: () {
                    Navigator.pop(ctx);
                    onVideoTap();
                  },
                ),
                _attachOption(
                  icon: Icons.motion_photos_on_rounded,
                  label: 'رسالة مرئية',
                  color: const Color(0xFF2196F3),
                  onTap: () {
                    Navigator.pop(ctx);
                    onVideoNoteTap();
                  },
                ),
                _attachOption(
                  icon: Icons.document_scanner_rounded,
                  label: 'مسح مستند',
                  color: const Color(0xFFD4AF37),
                  onTap: () {
                    Navigator.pop(ctx);
                    onScanDocumentTap();
                  },
                ),
                _attachOption(
                  icon: Icons.insert_drive_file_rounded,
                  label: 'مستند',
                  color: const Color(0xFF7F66FF),
                  onTap: () {
                    Navigator.pop(ctx);
                    onDocumentTap();
                  },
                ),
                _attachOption(
                  icon: Icons.headset_rounded,
                  label: 'صوت',
                  color: const Color(0xFFEE7B22),
                  onTap: () {
                    Navigator.pop(ctx);
                    onAudioTap();
                  },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Widget _attachOption({
  required IconData icon,
  required String label,
  required Color color,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: SizedBox(
      width: 72,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.4),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 25),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 11.5),
          ),
        ],
      ),
    ),
  );
}
