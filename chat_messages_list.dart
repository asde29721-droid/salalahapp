import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/theme/salalah_theme.dart';
import '../../models/message_model.dart';
import '../../screens/chat/chat_room_actions.dart';
import '../../services/chat_service.dart';
import 'chat_room_bars.dart';
import 'message_bubble.dart';

class ChatMessagesList extends StatelessWidget {
  final User currentUser;
  final String receiverId;
  final ChatService chatService;
  final ChatRoomActions roomActions;
  final String searchQuery;
  final Set<String> selectedIds;
  final ValueChanged<List<MessageModel>> onMessagesLoaded;
  final VoidCallback onMarkRead;
  final ValueChanged<String> onToggleSelect;
  final ValueChanged<MessageModel> onReply;

  const ChatMessagesList({
    super.key,
    required this.currentUser,
    required this.receiverId,
    required this.chatService,
    required this.roomActions,
    required this.searchQuery,
    required this.selectedIds,
    required this.onMessagesLoaded,
    required this.onMarkRead,
    required this.onToggleSelect,
    required this.onReply,
  });

  @override
  Widget build(BuildContext context) {
    final isSelectionMode = selectedIds.isNotEmpty;

    return StreamBuilder<List<MessageModel>>(
      stream: chatService.messagesStream(
        currentUserId: currentUser.uid,
        receiverId: receiverId,
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'تعذر تحميل الرسائل حالياً',
              style: TextStyle(color: Colors.white54),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              color: SalalahTheme.waGreenBright,
            ),
          );
        }

        final all = snapshot.data ?? const <MessageModel>[];
        onMessagesLoaded(all);

        if (all.any((m) => m.receiverId == currentUser.uid && !m.isRead)) {
          WidgetsBinding.instance.addPostFrameCallback((_) => onMarkRead());
        }

        MessageModel? pinnedMessage;
        for (final m in all) {
          if (m.isPinned && !m.isDeleted) {
            pinnedMessage = m;
            break;
          }
        }

        final messages = searchQuery.isEmpty
            ? all
            : all
                .where((m) => m.message.toLowerCase().contains(searchQuery))
                .toList();

        return Column(
          children: [
            PinnedMessageBanner(
              pinnedMessage: pinnedMessage,
              onUnpin: pinnedMessage == null
                  ? null
                  : () => roomActions.togglePin(
                        currentUser: currentUser,
                        message: pinnedMessage!,
                      ),
            ),
            Expanded(
              child: messages.isEmpty
                  ? Center(
                      child: Text(
                        searchQuery.isEmpty
                            ? 'ابدأ المحادثة الآمنة الآن'
                            : 'لا توجد رسائل مطابقة للبحث',
                        style: const TextStyle(color: Colors.white54),
                      ),
                    )
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(10),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        return MessageBubble(
                          message: message,
                          isMe: message.senderId == currentUser.uid,
                          currentUserId: currentUser.uid,
                          isSelected: selectedIds.contains(message.id),
                          isSelectionMode: isSelectionMode,
                          onToggleSelect: () => onToggleSelect(message.id),
                          onReply: () => onReply(message),
                          onForward: () => roomActions.forwardMessages(
                            context: context,
                            currentUser: currentUser,
                            messages: [message],
                          ),
                          onPin: () => roomActions.togglePin(
                            currentUser: currentUser,
                            message: message,
                          ),
                          onStar: () => roomActions.toggleStar(
                            currentUser: currentUser,
                            message: message,
                          ),
                          onEdit: () => roomActions.editMessage(
                            context: context,
                            currentUser: currentUser,
                            message: message,
                          ),
                          onReact: (emoji) => chatService.toggleReaction(
                            currentUserId: currentUser.uid,
                            receiverId: receiverId,
                            messageId: message.id,
                            emoji: emoji,
                            currentReaction: message.reactions[currentUser.uid],
                          ),
                          onDeleteForMe: () => roomActions.deleteForMe(
                            context: context,
                            currentUser: currentUser,
                            message: message,
                          ),
                          onDelete: () => chatService.deleteMessageForEveryone(
                            currentUserId: currentUser.uid,
                            receiverId: receiverId,
                            messageId: message.id,
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
