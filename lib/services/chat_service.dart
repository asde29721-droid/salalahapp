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
  }) async {
    final cleanMessage = message.trim();
    if (cleanMessage.isEmpty) return;

    final roomId = buildChatRoomId(senderId, receiverId);
    final roomRef = _firestore.collection('chat_rooms').doc(roomId);
    final now = FieldValue.serverTimestamp();

    final batch = _firestore.batch();

    batch.set(
      roomRef,
      {
        'participants': [senderId, receiverId],
        'lastMessage': cleanMessage,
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
      'type': 'text',
      'timestamp': now,
    });

    await batch.commit();
  }
}
