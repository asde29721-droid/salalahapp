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
    });
  }
}
