import 'package:flutter/material.dart';
import '../../core/theme/salalah_theme.dart';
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

  @override
  Widget build(BuildContext context) {
    final reply = replyingTo;
    if (reply == null) return const SizedBox.shrink();
    final senderLabel = reply.senderId == currentUid ? 'أنت' : receiverEmail;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 4, 10, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: SalalahTheme.surfaceDark,
        borderRadius: BorderRadius.circular(12),
        border: const Border(
          right: BorderSide(color: SalalahTheme.gold, width: 3.5),
        ),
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
                    color: SalalahTheme.gold,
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
  required VoidCallback onCameraTap,
  required VoidCallback onDocumentTap,
  required VoidCallback onAudioTap,
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: SalalahTheme.surfaceDark,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
            child: Wrap(
              spacing: 28,
              runSpacing: 20,
              alignment: WrapAlignment.center,
              children: [
                _attachOption(
                  icon: Icons.photo_library_rounded,
                  label: 'المعرض',
                  startColor: const Color(0xFFC86DD7),
                  endColor: const Color(0xFF7B1FA2),
                  onTap: () {
                    Navigator.pop(ctx);
                    onGalleryTap();
                  },
                ),
                _attachOption(
                  icon: Icons.camera_alt_rounded,
                  label: 'الكاميرا',
                  startColor: const Color(0xFFFF5E7E),
                  endColor: const Color(0xFFC2185B),
                  onTap: () {
                    Navigator.pop(ctx);
                    onCameraTap();
                  },
                ),
                _attachOption(
                  icon: Icons.insert_drive_file_rounded,
                  label: 'مستند',
                  startColor: const Color(0xFF9C88FF),
                  endColor: const Color(0xFF512DA8),
                  onTap: () {
                    Navigator.pop(ctx);
                    onDocumentTap();
                  },
                ),
                _attachOption(
                  icon: Icons.headset_rounded,
                  label: 'صوت',
                  startColor: const Color(0xFFFF9F43),
                  endColor: const Color(0xFFE65100),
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
  required Color startColor,
  required Color endColor,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: SizedBox(
      width: 68,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: SalalahTheme.attachmentCircleDecoration(
              startColor,
              endColor,
            ),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    ),
  );
}
