import 'package:cloud_firestore/cloud_firestore.dart';

class ChatService {
  final FirebaseFirestore _firestore;

  ChatService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// توليد معرّف ثابت وموحد لأي محادثة ثنائية بين مستخدمين
  String buildChatRoomId(String userA, String userB) {
    final ids = [userA.trim(), userB.trim()]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  /// تدفق قائمة المستخدمين المسجلين
  Stream<QuerySnapshot>> usersStream() {
    return _firestore.collection('users').snapshots();
  }

  /// تدفق الرسائل الخاصة بغرفة محادثة محددة
  Stream<QuerySnapshot>> messagesStream({
    required String currentUserId,
    required String receiverId,
  }) {
    final roomId = buildChatRoomId(currentUserId, receiverId);
    return _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  /// إرسال رسالة نصية وحفظ بيانات آخر رسالة في مستند الغرفة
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
