import 'package:flutter/material.dart';
import '../../core/theme/salalah_theme.dart';
import '../../models/message_model.dart';

class MessageReactionsBar extends StatelessWidget {
  final MessageModel message;
  final String? currentUserId;
  final bool isSelectionMode;
  final ValueChanged<String>? onReact;

  const MessageReactionsBar({
    super.key,
    required this.message,
    this.currentUserId,
    this.isSelectionMode = false,
    this.onReact,
  });

  @override
  Widget build(BuildContext context) {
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
            onTap: (!isSelectionMode && onReact != null)
                ? () => onReact!(entry.key)
                : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isMine
                    ? SalalahTheme.gold.withOpacity(0.22)
                    : SalalahTheme.surfaceDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isMine ? SalalahTheme.gold : Colors.white24,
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
}
