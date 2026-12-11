import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/salalah_theme.dart';
import '../../models/message_model.dart';

const List<String> _kQuickEmojis = ['👍', '❤️', '😂', '😮', '😢', '🙏'];

void showMessageActionsSheet({
  required BuildContext context,
  required MessageModel message,
  required bool isMe,
  required String copyableText,
  String? currentUserId,
  VoidCallback? onReply,
  VoidCallback? onForward,
  VoidCallback? onPin,
  VoidCallback? onStar,
  VoidCallback? onSelect,
  VoidCallback? onEdit,
  VoidCallback? onDeleteForMe,
  VoidCallback? onDeleteForEveryone,
  ValueChanged<String>? onReact,
}) {
  final myReaction =
      currentUserId != null ? message.reactions[currentUserId] : null;
  final isStarred =
      currentUserId != null && message.isStarredByUser(currentUserId);

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: SalalahTheme.surfaceDark,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!message.isDeleted && onReact != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: _kQuickEmojis.map((emoji) {
                        final isSelected = myReaction == emoji;
                        return InkWell(
                          onTap: () {
                            Navigator.pop(ctx);
                            onReact(emoji);
                          },
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? SalalahTheme.gold.withOpacity(0.25)
                                  : Colors.white10,
                              shape: BoxShape.circle,
                              border: isSelected
                                  ? Border.all(
                                      color: SalalahTheme.gold,
                                      width: 1.2,
                                    )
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
                    leading: const Icon(
                      Icons.reply_rounded,
                      color: SalalahTheme.gold,
                    ),
                    title:
                        const Text('رد', style: TextStyle(color: Colors.white)),
                    onTap: () {
                      Navigator.pop(ctx);
                      onReply();
                    },
                  ),
                if (!message.isDeleted && onForward != null)
                  ListTile(
                    leading: const Icon(
                      Icons.shortcut_rounded,
                      color: SalalahTheme.gold,
                    ),
                    title: const Text(
                      'إعادة توجيه',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onForward();
                    },
                  ),
                if (!message.isDeleted && onPin != null)
                  ListTile(
                    leading: Icon(
                      message.isPinned
                          ? Icons.push_pin_outlined
                          : Icons.push_pin_rounded,
                      color: SalalahTheme.gold,
                    ),
                    title: Text(
                      message.isPinned ? 'إلغاء تثبيت الرسالة' : 'تثبيت الرسالة',
                      style: const TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onPin();
                    },
                  ),
                if (!message.isDeleted && onStar != null)
                  ListTile(
                    leading: Icon(
                      isStarred
                          ? Icons.star_border_rounded
                          : Icons.star_rounded,
                      color: SalalahTheme.gold,
                    ),
                    title: Text(
                      isStarred ? 'إزالة النجمة' : 'تمييز بنجمة',
                      style: const TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onStar();
                    },
                  ),
                if (onSelect != null)
                  ListTile(
                    leading: const Icon(
                      Icons.checklist_rounded,
                      color: Colors.white70,
                    ),
                    title: const Text(
                      'تحديد متعدد',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onSelect();
                    },
                  ),
                if (isMe &&
                    !message.isDeleted &&
                    message.type == 'text' &&
                    onEdit != null)
                  ListTile(
                    leading: const Icon(
                      Icons.edit_rounded,
                      color: SalalahTheme.gold,
                    ),
                    title: const Text(
                      'تعديل الرسالة',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onEdit();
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
                      onDeleteForMe();
                    },
                  ),
                if (isMe && !message.isDeleted && onDeleteForEveryone != null)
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
                      onDeleteForEveryone();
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
