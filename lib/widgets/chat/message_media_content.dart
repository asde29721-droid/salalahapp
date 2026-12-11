import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/salalah_theme.dart';
import '../../models/message_model.dart';
import 'media_album_and_note.dart';
import 'video_message_player.dart';
import 'voice_message_player.dart';

class MessageMediaContent extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final bool isSelectionMode;
  final VoidCallback? onToggleSelect;

  const MessageMediaContent({
    super.key,
    required this.message,
    required this.isMe,
    this.isSelectionMode = false,
    this.onToggleSelect,
  });

  static String extractCaption(MessageModel message) {
    var text = message.message.trim();
    if (text.startsWith('[HD]')) text = text.substring(4).trim();
    if (text.startsWith('🖼️ ألبوم')) return '';
    const placeholders = {
      '📷 صورة',
      '📷 صورة (HD)',
      '🎥 فيديو',
      '🎥 فيديو (HD)',
      '🎥 رسالة مرئية',
    };
    return placeholders.contains(text) ? '' : text;
  }

  bool get _isHdMedia {
    final text = message.message.trim();
    return text.startsWith('[HD]') || text.endsWith('(HD)');
  }

  void _openFullImage(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(10),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(child: Image.network(url, fit: BoxFit.contain)),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDocument(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح المستند حالياً')),
      );
    }
  }

  Widget _buildDocumentCard(BuildContext context, String url) {
    return InkWell(
      onTap:
          isSelectionMode ? onToggleSelect : () => _openDocument(context, url),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 225,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(10),
          border:
              Border.all(color: SalalahTheme.gold.withOpacity(0.45), width: 0.9),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: SalalahTheme.gold.withOpacity(0.18),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.insert_drive_file_rounded,
                color: SalalahTheme.gold,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.message.isNotEmpty ? message.message : 'مستند',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'اضغط لفتح المستند',
                    style: TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.open_in_new_rounded,
              color: SalalahTheme.gold,
              size: 17,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageContent(BuildContext context, String url) {
    return GestureDetector(
      onTap:
          isSelectionMode ? onToggleSelect : () => _openFullImage(context, url),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              url,
              width: 225,
              height: 220,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(
                width: 225,
                height: 100,
                child: Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white54,
                    size: 36,
                  ),
                ),
              ),
            ),
          ),
          if (_isHdMedia)
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: SalalahTheme.gold, width: 1),
                ),
                child: const Text(
                  'HD',
                  style: TextStyle(
                    color: SalalahTheme.gold,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasUrl = message.mediaUrl?.trim().isNotEmpty ?? false;
    if (message.isDeleted || !hasUrl) {
      return Text(
        message.isDeleted ? '🚫 تم حذف هذه الرسالة' : message.message,
        style: TextStyle(
          color: message.isDeleted ? Colors.white54 : Colors.white,
          fontSize: 15.5,
          fontStyle: message.isDeleted ? FontStyle.italic : FontStyle.normal,
        ),
      );
    }

    final url = message.mediaUrl!;
    final caption = extractCaption(message);

    switch (message.type) {
      case 'image':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImageContent(context, url),
            if (caption.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  caption,
                  style: const TextStyle(color: Colors.white, fontSize: 14.5),
                ),
              ),
          ],
        );
      case 'album':
        return MediaAlbumGrid(mediaUrlJson: url, caption: caption);
      case 'video':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            VideoMessageCard(videoUrl: url, isHd: _isHdMedia, caption: caption),
            if (caption.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  caption,
                  style: const TextStyle(color: Colors.white, fontSize: 14.5),
                ),
              ),
          ],
        );
      case 'video_note':
        return VideoNoteBubble(videoUrl: url);
      case 'audio':
        return VoiceMessagePlayer(
          audioUrl: url,
          isMe: isMe,
          fallbackLabel:
              message.message.isNotEmpty ? message.message : 'رسالة صوتية',
        );
      case 'file':
        return _buildDocumentCard(context, url);
      default:
        return Text(
          message.message,
          style: const TextStyle(color: Colors.white, fontSize: 15.5),
        );
    }
  }
}
