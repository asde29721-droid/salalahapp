import 'package:flutter/material.dart';
import '../../core/theme/salalah_theme.dart';
import '../../models/message_model.dart';

class PinnedMessageBanner extends StatelessWidget {
  final MessageModel? pinnedMessage;
  final VoidCallback? onUnpin;

  const PinnedMessageBanner({
    super.key,
    required this.pinnedMessage,
    this.onUnpin,
  });

  @override
  Widget build(BuildContext context) {
    final msg = pinnedMessage;
    if (msg == null || msg.isDeleted) return const SizedBox.shrink();

    final preview = msg.message.trim().isNotEmpty
        ? msg.message.trim()
        : (msg.type == 'audio' ? 'رسالة صوتية' : 'ملف وسائط');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: SalalahTheme.surfaceDark,
        border: Border(
          bottom: BorderSide(
            color: SalalahTheme.gold.withOpacity(0.35),
            width: 0.9,
          ),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.push_pin_rounded,
            size: 17,
            color: SalalahTheme.gold,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'رسالة مثبتة',
                  style: TextStyle(
                    color: SalalahTheme.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  preview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          if (onUnpin != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, color: Colors.white54, size: 18),
              onPressed: onUnpin,
            ),
        ],
      ),
    );
  }
}

class SelectionActionBar extends StatelessWidget {
  final int selectedCount;
  final VoidCallback onClose;
  final VoidCallback onForward;
  final VoidCallback onStar;
  final VoidCallback onDelete;

  const SelectionActionBar({
    super.key,
    required this.selectedCount,
    required this.onClose,
    required this.onForward,
    required this.onStar,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: SalalahTheme.surfaceDark,
        border: Border(
          bottom: BorderSide(
            color: SalalahTheme.gold.withOpacity(0.5),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: onClose,
          ),
          const SizedBox(width: 4),
          Text(
            'محدد: $selectedCount',
            style: const TextStyle(
              color: SalalahTheme.gold,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'إعادة توجيه',
            icon: const Icon(Icons.shortcut_rounded, color: SalalahTheme.gold),
            onPressed: onForward,
          ),
          IconButton(
            tooltip: 'تمييز بنجمة',
            icon: const Icon(Icons.star_rounded, color: SalalahTheme.gold),
            onPressed: onStar,
          ),
          IconButton(
            tooltip: 'حذف المحدد',
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Colors.redAccent,
            ),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
