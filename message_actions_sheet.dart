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
  VoidCallback? onEdit,
  VoidCallback? onDeleteForMe,
  VoidCallback? onDeleteForEveryone,
  ValueChanged<String>? onReact,
}) {
  final myReaction =
      currentUserId != null ? message.reactions[currentUserId] : null;

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: SalalahTheme.surfaceDark,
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
                  title: const Text('رد', style: TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.pop(ctx);
                    onReply();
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
                  title:
                      const Text('نسخ', style: TextStyle(color: Colors.white)),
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
      );
    },
  );
}
