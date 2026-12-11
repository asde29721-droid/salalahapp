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
      if (replyToId != null) 'replyToId': replyToId,
      if (replyToText != null) 'replyToText': replyToText,
      if (replyToSender != null) 'replyToSender': replyToSender,
      'timestamp': now,
    });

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
