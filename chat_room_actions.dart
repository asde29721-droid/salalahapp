import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/theme/salalah_theme.dart';
import '../../models/message_model.dart';
import '../../services/chat_service.dart';
import '../../widgets/chat/chat_room_dialogs.dart';

class ChatRoomActions {
  final ChatService chatService;
  final String receiverId;
  final void Function(String message) onNotice;

  const ChatRoomActions({
    required this.chatService,
    required this.receiverId,
    required this.onNotice,
  });

  Future<bool> forwardMessages({
    required BuildContext context,
    required User currentUser,
    required List<MessageModel> messages,
  }) async {
    if (messages.isEmpty) return false;
    final target = await showForwardTargetDialog(
      context: context,
      currentUserId: currentUser.uid,
      excludeUserId: receiverId,
      messagesCount: messages.length,
    );
    if (target == null) return false;

    try {
      await chatService.forwardMessages(
        senderId: currentUser.uid,
        senderEmail: currentUser.email ?? '',
        targetReceiverId: target.uid,
        targetReceiverEmail: target.email,
        messages: messages,
      );
      onNotice('تمت إعادة التوجيه إلى ${target.name}');
      return true;
    } catch (_) {
      onNotice('تعذر إعادة توجيه الرسالة حالياً');
      return false;
    }
  }

  Future<void> togglePin({
    required User currentUser,
    required MessageModel message,
  }) async {
    final nextPin = !message.isPinned;
    try {
      await chatService.togglePinMessage(
        currentUserId: currentUser.uid,
        receiverId: receiverId,
        messageId: message.id,
        pin: nextPin,
      );
      onNotice(nextPin ? 'تم تثبيت الرسالة' : 'تم إلغاء تثبيت الرسالة');
    } catch (_) {
      onNotice('تعذر تحديث حالة التثبيت');
    }
  }

  Future<void> toggleStar({
    required User currentUser,
    required MessageModel message,
  }) async {
    final nextStar = !message.isStarredByUser(currentUser.uid);
    try {
      await chatService.toggleStarMessage(
        currentUserId: currentUser.uid,
        receiverId: receiverId,
        messageId: message.id,
        star: nextStar,
      );
      onNotice(nextStar ? 'تم التمييز بنجمة' : 'تمت إزالة النجمة');
    } catch (_) {
      onNotice('تعذر تحديث النجمة');
    }
  }

  Future<bool> starBatch({
    required User currentUser,
    required List<String> messageIds,
  }) async {
    if (messageIds.isEmpty) return false;
    try {
      await chatService.starMessagesBatch(
        currentUserId: currentUser.uid,
        receiverId: receiverId,
        messageIds: messageIds,
        star: true,
      );
      onNotice('تم تمييز ${messageIds.length} رسائل بنجمة');
      return true;
    } catch (_) {
      onNotice('تعذر تمييز الرسائل المحددة');
      return false;
    }
  }

  Future<bool> deleteForMeBatch({
    required User currentUser,
    required List<String> messageIds,
  }) async {
    if (messageIds.isEmpty) return false;
    try {
      await chatService.deleteMessagesForMeBatch(
        currentUserId: currentUser.uid,
        receiverId: receiverId,
        messageIds: messageIds,
      );
      onNotice('تم حذف ${messageIds.length} رسائل لديك');
      return true;
    } catch (_) {
      onNotice('تعذر حذف الرسائل المحددة');
      return false;
    }
  }

  Future<void> editMessage({
    required BuildContext context,
    required User currentUser,
    required MessageModel message,
  }) async {
    final updatedText = await showEditMessageDialog(
      context: context,
      initialText: message.message,
    );
    if (updatedText == null ||
        updatedText.isEmpty ||
        updatedText == message.message.trim()) {
      return;
    }
    try {
      await chatService.editMessage(
        currentUserId: currentUser.uid,
        receiverId: receiverId,
        messageId: message.id,
        newMessage: updatedText,
      );
    } catch (_) {
      onNotice('تعذر تعديل الرسالة حالياً');
    }
  }

  Future<void> deleteForMe({
    required BuildContext context,
    required User currentUser,
    required MessageModel message,
  }) async {
    try {
      await chatService.deleteMessageForMe(
        currentUserId: currentUser.uid,
        receiverId: receiverId,
        messageId: message.id,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('تم حذف الرسالة لديك فقط'),
          action: SnackBarAction(
            label: 'تراجع',
            textColor: SalalahTheme.gold,
            onPressed: () => chatService.undoDeleteMessageForMe(
              currentUserId: currentUser.uid,
              receiverId: receiverId,
              messageId: message.id,
            ),
          ),
        ),
      );
    } catch (_) {
      onNotice('تعذر حذف الرسالة حالياً');
    }
  }
}
