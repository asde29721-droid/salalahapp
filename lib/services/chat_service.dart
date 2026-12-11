import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/message_model.dart';

class ChatService {
  final FirebaseFirestore _firestore;

  ChatService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  String buildChatRoomId(String userA, String userB) {
    final ids = [userA.trim(), userB.trim()]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  Stream<QuerySnapshot> usersStream() {
    return _firestore.collection('users').snapshots();
  }

  Stream<DocumentSnapshot> userStatusStream(String userId) {
    return _firestore.collection('users').doc(userId).snapshots();
  }

  Future<void> setUserPresence({
    required String userId,
    required bool isOnline,
  }) async {
    await _firestore.collection('users').doc(userId).set({
      'isOnline': isOnline,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> setTypingStatus({
    required String currentUserId,
    required String receiverId,
    required bool isTyping,
  }) async {
    final roomId = buildChatRoomId(currentUserId, receiverId);
    await _firestore.collection('chat_rooms').doc(roomId).set({
      'typing': {currentUserId: isTyping},
    }, SetOptions(merge: true));
  }

  Stream<bool> typingStatusStream({
    required String currentUserId,
    required String receiverId,
  }) {
    final roomId = buildChatRoomId(currentUserId, receiverId);
    return _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .snapshots()
        .map((doc) {
      final data = doc.data();
      final typingMap = data?['typing'];
      if (typingMap is Map<String, dynamic>) {
        return typingMap[receiverId] == true;
      }
      return false;
    });
  }

  Stream<List<MessageModel>> messagesStream({
    required String currentUserId,
    required String receiverId,
    int limit = 50,
  }) {
    final roomId = buildChatRoomId(currentUserId, receiverId);
    return _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => MessageModel.fromFirestore(doc))
              .where((msg) => !msg.isDeletedForUser(currentUserId))
              .toList(),
        );
  }

  Future<void> sendTextMessage({
    required String senderId,
    required String senderEmail,
    required String receiverId,
    required String receiverEmail,
    required String message,
    String type = 'text',
    String? mediaUrl,
    String? replyToId,
    String? replyToText,
    String? replyToSender,
    bool isForwarded = false,
  }) async {
    final cleanMessage = message.trim();
    if (cleanMessage.isEmpty && (mediaUrl == null || mediaUrl.isEmpty)) return;

    final roomId = buildChatRoomId(senderId, receiverId);
    final roomRef = _firestore.collection('chat_rooms').doc(roomId);
    final now = FieldValue.serverTimestamp();
    final batch = _firestore.batch();

    batch.set(
      roomRef,
      {
        'participants': [senderId, receiverId],
        'lastMessage': cleanMessage.isNotEmpty ? cleanMessage : 'ملف وسائط',
        'lastSenderId': senderId,
        'updatedAt': now,
        'typing': {senderId: false},
      },
      SetOptions(merge: true),
    );

    final newMessageRef = roomRef.collection('messages').doc();
    batch.set(newMessageRef, {
      'senderId': senderId,
      'senderEmail': senderEmail,
      'receiverId': receiverId,
      'receiverEmail': receiverEmail,
      'message': cleanMessage,
      'type': type,
      if (mediaUrl != null) 'mediaUrl': mediaUrl,
      'isRead': false,
      'isDeleted': false,
      'isEdited': false,
      'isForwarded': isForwarded,
      'isPinned': false,
      if (replyToId != null) 'replyToId': replyToId,
      if (replyToText != null) 'replyToText': replyToText,
      if (replyToSender != null) 'replyToSender': replyToSender,
      'timestamp': now,
    });

    await batch.commit();
  }

  Future<void> forwardMessages({
    required String senderId,
    required String senderEmail,
    required String targetReceiverId,
    required String targetReceiverEmail,
    required List<MessageModel> messages,
  }) async {
    final validMessages = messages
        .where((m) =>
            !m.isDeleted &&
            (m.message.trim().isNotEmpty ||
                (m.mediaUrl != null && m.mediaUrl!.isNotEmpty)))
        .toList();
    if (validMessages.isEmpty) return;

    final roomId = buildChatRoomId(senderId, targetReceiverId);
    final roomRef = _firestore.collection('chat_rooms').doc(roomId);
    final now = FieldValue.serverTimestamp();
    final batch = _firestore.batch();

    final lastMsg = validMessages.last;
    final previewText = lastMsg.message.trim().isNotEmpty
        ? lastMsg.message.trim()
        : 'ملف وسائط';

    batch.set(
      roomRef,
      {
        'participants': [senderId, targetReceiverId],
        'lastMessage': previewText,
        'lastSenderId': senderId,
        'updatedAt': now,
        'typing': {senderId: false},
      },
      SetOptions(merge: true),
    );

    for (final msg in validMessages) {
      final newMessageRef = roomRef.collection('messages').doc();
      batch.set(newMessageRef, {
        'senderId': senderId,
        'senderEmail': senderEmail,
        'receiverId': targetReceiverId,
        'receiverEmail': targetReceiverEmail,
        'message': msg.message.trim(),
        'type': msg.type,
        if (msg.mediaUrl != null && msg.mediaUrl!.isNotEmpty)
          'mediaUrl': msg.mediaUrl,
        'isRead': false,
        'isDeleted': false,
        'isEdited': false,
        'isForwarded': true,
        'isPinned': false,
        'timestamp': now,
      });
    }

    await batch.commit();
  }

  Future<void> togglePinMessage({
    required String currentUserId,
    required String receiverId,
    required String messageId,
    required bool pin,
  }) async {
    final roomId = buildChatRoomId(currentUserId, receiverId);
    final messagesRef = _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages');

    final batch = _firestore.batch();

    if (pin) {
      final existingPinned =
          await messagesRef.where('isPinned', isEqualTo: true).get();
      for (final doc in existingPinned.docs) {
        if (doc.id != messageId) {
          batch.update(doc.reference, {
            'isPinned': false,
            'pinnedAt': FieldValue.delete(),
            'pinnedBy': FieldValue.delete(),
          });
        }
      }
      batch.update(messagesRef.doc(messageId), {
        'isPinned': true,
        'pinnedAt': FieldValue.serverTimestamp(),
        'pinnedBy': currentUserId,
      });
    } else {
      batch.update(messagesRef.doc(messageId), {
        'isPinned': false,
        'pinnedAt': FieldValue.delete(),
        'pinnedBy': FieldValue.delete(),
      });
    }

    await batch.commit();
  }

  Future<void> toggleStarMessage({
    required String currentUserId,
    required String receiverId,
    required String messageId,
    required bool star,
  }) async {
    final roomId = buildChatRoomId(currentUserId, receiverId);
    await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({
      'starredBy': star
          ? FieldValue.arrayUnion([currentUserId])
          : FieldValue.arrayRemove([currentUserId]),
    });
  }

  Future<void> starMessagesBatch({
    required String currentUserId,
    required String receiverId,
    required List<String> messageIds,
    required bool star,
  }) async {
    if (messageIds.isEmpty) return;
    final roomId = buildChatRoomId(currentUserId, receiverId);
    final messagesRef = _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages');
    final batch = _firestore.batch();

    for (final id in messageIds) {
      batch.update(messagesRef.doc(id), {
        'starredBy': star
            ? FieldValue.arrayUnion([currentUserId])
            : FieldValue.arrayRemove([currentUserId]),
      });
    }
    await batch.commit();
  }

  Future<void> deleteMessagesForMeBatch({
    required String currentUserId,
    required String receiverId,
    required List<String> messageIds,
  }) async {
    if (messageIds.isEmpty) return;
    final roomId = buildChatRoomId(currentUserId, receiverId);
    final messagesRef = _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages');
    final batch = _firestore.batch();

    for (final id in messageIds) {
      batch.update(messagesRef.doc(id), {
        'deletedFor': FieldValue.arrayUnion([currentUserId]),
      });
    }
    await batch.commit();
  }

  Future<void> markMessagesAsRead({
    required String currentUserId,
    required String receiverId,
  }) async {
    final roomId = buildChatRoomId(currentUserId, receiverId);
    final unread = await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .where('receiverId', isEqualTo: currentUserId)
        .where('isRead', isEqualTo: false)
        .get();

    if (unread.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> toggleReaction({
    required String currentUserId,
    required String receiverId,
    required String messageId,
    required String emoji,
    String? currentReaction,
  }) async {
    final roomId = buildChatRoomId(currentUserId, receiverId);
    final messageRef = _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId);

    final shouldRemove = currentReaction == emoji;
    await messageRef.update({
      'reactions.$currentUserId':
          shouldRemove ? FieldValue.delete() : emoji,
    });
  }

  Future<void> editMessage({
    required String currentUserId,
    required String receiverId,
    required String messageId,
    required String newMessage,
  }) async {
    final cleanText = newMessage.trim();
    if (cleanText.isEmpty) return;

    final roomId = buildChatRoomId(currentUserId, receiverId);
    await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({
      'message': cleanText,
      'isEdited': true,
      'editedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteMessageForMe({
    required String currentUserId,
    required String receiverId,
    required String messageId,
  }) async {
    final roomId = buildChatRoomId(currentUserId, receiverId);
    await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({
      'deletedFor': FieldValue.arrayUnion([currentUserId]),
    });
  }

  Future<void> undoDeleteMessageForMe({
    required String currentUserId,
    required String receiverId,
    required String messageId,
  }) async {
    final roomId = buildChatRoomId(currentUserId, receiverId);
    await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({
      'deletedFor': FieldValue.arrayRemove([currentUserId]),
    });
  }

  Future<void> deleteMessageForEveryone({
    required String currentUserId,
    required String receiverId,
    required String messageId,
  }) async {
    final roomId = buildChatRoomId(currentUserId, receiverId);
    await _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .doc(messageId)
        .update({
      'isDeleted': true,
      'isPinned': false,
      'message': 'تم حذف هذه الرسالة',
      'mediaUrl': null,
      'reactions': FieldValue.delete(),
    });
  }

  Future<void> clearChat({
    required String currentUserId,
    required String receiverId,
  }) async {
    final roomId = buildChatRoomId(currentUserId, receiverId);
    final messagesRef = _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages');
    final snapshot = await messagesRef.get();
    if (snapshot.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Future<void> toggleMuteChat({
    required String currentUserId,
    required String receiverId,
    required bool mute,
  }) async {
    final roomId = buildChatRoomId(currentUserId, receiverId);
    await _firestore.collection('users').doc(currentUserId).set({
      'mutedChats': mute
          ? FieldValue.arrayUnion([roomId])
          : FieldValue.arrayRemove([roomId]),
    }, SetOptions(merge: true));
  }

  Future<void> toggleBlockUser({
    required String currentUserId,
    required String targetUserId,
    required bool block,
  }) async {
    await _firestore.collection('users').doc(currentUserId).set({
      'blockedUsers': block
          ? FieldValue.arrayUnion([targetUserId])
          : FieldValue.arrayRemove([targetUserId]),
    }, SetOptions(merge: true));
  }
}
