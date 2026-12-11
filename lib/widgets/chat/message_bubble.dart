import 'package:flutter/material.dart';
import '../../core/theme/salalah_theme.dart';
import '../../models/message_model.dart';
import 'message_actions_sheet.dart';
import 'message_media_content.dart';
import 'message_reactions_bar.dart';

class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final String? currentUserId;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback? onToggleSelect;
  final VoidCallback? onReply;
  final VoidCallback? onForward;
  final VoidCallback? onPin;
  final VoidCallback? onStar;
  final VoidCallback? onDelete;
  final VoidCallback? onDeleteForMe;
  final VoidCallback? onEdit;
  final ValueChanged<String>? onReact;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.currentUserId,
    this.isSelected = false,
    this.isSelectionMode = false,
    this.onToggleSelect,
    this.onReply,
    this.onForward,
    this.onPin,
    this.onStar,
    this.onDelete,
    this.onDeleteForMe,
    this.onEdit,
    this.onReact,
  });

  static const Color _myBubbleDark = Color(0xFF005C4B);
  static const Color _otherBubbleDark = Color(0xFF1F2C34);

  String _formatTime(DateTime? time) {
    if (time == null) return '';
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Widget _buildReplyPreview() {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(8),
        border: const Border(
          right: BorderSide(color: SalalahTheme.gold, width: 3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message.replyToSender ?? 'رد',
            style: const TextStyle(
              color: SalalahTheme.gold,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            message.replyToText ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final timeText = _formatTime(message.timestamp);
    final hasReply =
        !message.isDeleted && (message.replyToText?.trim().isNotEmpty ?? false);
    final isStarred =
        currentUserId != null && message.isStarredByUser(currentUserId!);
    final copyableText = message.type == 'text'
        ? message.message
        : MessageMediaContent.extractCaption(message);

    return Dismissible(
      key: ValueKey('swipe_${message.id}'),
      direction: (message.isDeleted || isSelectionMode)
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
          child: Icon(Icons.reply_rounded, color: SalalahTheme.gold),
        ),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: isSelectionMode ? onToggleSelect : null,
        onLongPress: isSelectionMode
            ? onToggleSelect
            : () => showMessageActionsSheet(
                  context: context,
                  message: message,
                  isMe: isMe,
                  copyableText: copyableText,
                  currentUserId: currentUserId,
                  onReply: onReply,
                  onForward: onForward,
                  onPin: onPin,
                  onStar: onStar,
                  onSelect: onToggleSelect,
                  onEdit: onEdit,
                  onDeleteForMe: onDeleteForMe,
                  onDeleteForEveryone: onDelete,
                  onReact: onReact,
                ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: isSelected
                ? SalalahTheme.gold.withOpacity(0.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Align(
            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
            child: Column(
              crossAxisAlignment:
                  isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 4, bottom: 2),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.78,
                  ),
                  decoration: BoxDecoration(
                    color: isMe ? _myBubbleDark : _otherBubbleDark,
                    border: isSelected
                        ? Border.all(
                            color: SalalahTheme.gold.withOpacity(0.85),
                            width: 1.2,
                          )
                        : null,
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
                      if (message.isForwarded && !message.isDeleted)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.shortcut_rounded,
                                size: 13,
                                color: Colors.white60,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'مُعاد توجيهها',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (hasReply) _buildReplyPreview(),
                      MessageMediaContent(
                        message: message,
                        isMe: isMe,
                        isSelectionMode: isSelectionMode,
                        onToggleSelect: onToggleSelect,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (message.isPinned && !message.isDeleted) ...[
                            const Icon(
                              Icons.push_pin_rounded,
                              size: 12,
                              color: SalalahTheme.gold,
                            ),
                            const SizedBox(width: 4),
                          ],
                          if (isStarred && !message.isDeleted) ...[
                            const Icon(
                              Icons.star_rounded,
                              size: 13,
                              color: SalalahTheme.gold,
                            ),
                            const SizedBox(width: 4),
                          ],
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
                MessageReactionsBar(
                  message: message,
                  currentUserId: currentUserId,
                  isSelectionMode: isSelectionMode,
                  onReact: onReact,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
