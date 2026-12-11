import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/message_model.dart';
import 'media_album_and_note.dart';
import 'video_message_player.dart';
import 'voice_message_player.dart';

class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final String? currentUserId;
  final VoidCallback? onReply;
  final VoidCallback? onDelete;
  final VoidCallback? onDeleteForMe;
  final VoidCallback? onEdit;
  final ValueChanged<String>? onReact;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.currentUserId,
    this.onReply,
    this.onDelete,
    this.onDeleteForMe,
    this.onEdit,
    this.onReact,
  });

  static const Color _myBubbleDark = Color(0xFF005C4B);
  static const Color _otherBubbleDark = Color(0xFF1F2C34);
  static const Color _gold = Color(0xFFD4AF37);
  static const List<String> _quickEmojis = ['👍', '❤️', '😂', '😮', '😢', '🙏'];

  bool get _isHdMedia {
    final text = message.message.trim();
    return text.startsWith('[HD]') || text.endsWith('(HD)');
  }

  String get _mediaCaption {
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

  String _formatTime(DateTime? time) {
    if (time == null) return '';
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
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

  void _showMessageActions(BuildContext context) {
    final copyableText =
        message.type == 'text' ? message.message : _mediaCaption;
    final myReaction =
        currentUserId != null ? message.reactions[currentUserId] : null;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141F26),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!message.isDeleted && onReact != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: _quickEmojis.map((emoji) {
                        final isSelected = myReaction == emoji;
                        return InkWell(
                          onTap: () {
                            Navigator.pop(ctx);
                            onReact?.call(emoji);
                          },
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? _gold.withOpacity(0.25)
                                  : Colors.white10,
                              shape: BoxShape.circle,
                              border: isSelected
                                  ? Border.all(color: _gold, width: 1.2)
                                  : null,
                            ),
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 22),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                if (!message.isDeleted && onReact != null)
                  const Divider(color: Colors.white12, height: 12),
                if (!message.isDeleted && onReply != null)
                  ListTile(
                    leading: const Icon(Icons.reply_rounded, color: _gold),
                    title: const Text(
                      'رد',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onReply?.call();
                    },
                  ),
                if (isMe &&
                    !message.isDeleted &&
                    message.type == 'text' &&
                    onEdit != null)
                  ListTile(
                    leading: const Icon(Icons.edit_rounded, color: _gold),
                    title: const Text(
                      'تعديل الرسالة',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onEdit?.call();
                    },
                  ),
                if (!message.isDeleted && copyableText.isNotEmpty)
                  ListTile(
                    leading:
                        const Icon(Icons.copy_rounded, color: Colors.white70),
                    title: const Text(
                      'نسخ',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: copyableText));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم نسخ الرسالة')),
                      );
                    },
                  ),
                if (onDeleteForMe != null)
                  ListTile(
                    leading: const Icon(
                      Icons.visibility_off_outlined,
                      color: Colors.orangeAccent,
                    ),
                    title: const Text(
                      'حذف لدي فقط',
                      style: TextStyle(color: Colors.orangeAccent),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onDeleteForMe?.call();
                    },
                  ),
                if (isMe && !message.isDeleted && onDelete != null)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.redAccent,
                    ),
                    title: const Text(
                      'حذف لدى الجميع',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onDelete?.call();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildReactionsBar() {
    if (message.isDeleted || message.reactions.isEmpty) {
      return const SizedBox.shrink();
    }

    final counts = <String, int>{};
    for (final emoji in message.reactions.values) {
      counts[emoji] = (counts[emoji] ?? 0) + 1;
    }
    final myReaction =
        currentUserId != null ? message.reactions[currentUserId] : null;

    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 2),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: counts.entries.map((entry) {
          final isMine = myReaction == entry.key;
          return GestureDetector(
            onTap: onReact != null ? () => onReact!(entry.key) : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isMine
                    ? _gold.withOpacity(0.22)
                    : const Color(0xFF141F26),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isMine ? _gold : Colors.white24,
                  width: 0.9,
                ),
              ),
              child: Text(
                entry.value > 1 ? '${entry.key} ${entry.value}' : entry.key,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDocumentCard(BuildContext context, String url) {
    return InkWell(
      onTap: () => _openDocument(context, url),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 225,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _gold.withOpacity(0.45), width: 0.9),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _gold.withOpacity(0.18),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.insert_drive_file_rounded,
                color: _gold,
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
            const Icon(Icons.open_in_new_rounded, color: _gold, size: 17),
          ],
        ),
      ),
    );
  }

  Widget _buildImageContent(BuildContext context, String url) {
    return GestureDetector(
      onTap: () => _openFullImage(context, url),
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
                  border: Border.all(color: _gold, width: 1),
                ),
                child: const Text(
                  'HD',
                  style: TextStyle(
                    color: _gold,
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

  Widget _buildBodyContent(BuildContext context, String caption) {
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

  @override
  Widget build(BuildContext context) {
    final timeText = _formatTime(message.timestamp);
    final hasReply =
        !message.isDeleted && (message.replyToText?.trim().isNotEmpty ?? false);

    return Dismissible(
      key: ValueKey('swipe_${message.id}'),
      direction: message.isDeleted
          ? DismissDirection.none
          : DismissDirection.startToEnd,
      confirmDismiss: (_) async {
        onReply?.call();
        return false;
      },
      background: const Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 18),
          child: Icon(Icons.reply_rounded, color: _gold),
        ),
      ),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onLongPress: () => _showMessageActions(context),
              child: Container(
                margin: const EdgeInsets.only(top: 4, bottom: 2),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.78,
                ),
                decoration: BoxDecoration(
                  color: isMe ? _myBubbleDark : _otherBubbleDark,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(14),
                    topRight: const Radius.circular(14),
                    bottomLeft: isMe
                        ? const Radius.circular(14)
                        : const Radius.circular(4),
                    bottomRight: isMe
                        ? const Radius.circular(4)
                        : const Radius.circular(14),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x24000000),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasReply)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.circular(8),
                          border: const Border(
                            right: BorderSide(color: _gold, width: 3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.replyToSender ?? 'رد',
                              style: const TextStyle(
                                color: _gold,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              message.replyToText ?? '',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    _buildBodyContent(context, _mediaCaption),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (message.isEdited && !message.isDeleted) ...[
                          const Text(
                            'معدلة',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 10,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          const SizedBox(width: 5),
                        ],
                        if (timeText.isNotEmpty)
                          Text(
                            timeText,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 10.5,
                            ),
                          ),
                        if (isMe) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.done_all_rounded,
                            size: 15,
                            color: message.isRead
                                ? const Color(0xFF53BDEB)
                                : Colors.white54,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            _buildReactionsBar(),
          ],
        ),
      ),
    );
  }
}
