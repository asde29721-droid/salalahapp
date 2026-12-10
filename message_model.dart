import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String id;
  final String senderId;
  final String senderEmail;
  final String receiverId;
  final String receiverEmail;
  final String message;
  final String type;
  final DateTime? timestamp;

  const MessageModel({
    required this.id,
    required this.senderId,
    required this.senderEmail,
    required this.receiverId,
    required this.receiverEmail,
    required this.message,
    this.type = 'text',
    this.timestamp,
  });

  factory MessageModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? const {};
    final rawTimestamp = data['timestamp'];
    return MessageModel(
      id: doc.id,
      senderId: (data['senderId'] as String?) ?? '',
      senderEmail: (data['senderEmail'] as String?) ?? '',
      receiverId: (data['receiverId'] as String?) ?? '',
      receiverEmail: (data['receiverEmail'] as String?) ?? '',
      message: (data['message'] as String?) ?? '',
      type: (data['type'] as String?) ?? 'text',
      timestamp: rawTimestamp is Timestamp ? rawTimestamp.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'senderEmail': senderEmail,
      'receiverId': receiverId,
      'receiverEmail': receiverEmail,
      'message': message,
      'type': type,
      'timestamp': timestamp != null
          ? Timestamp.fromDate(timestamp!)
          : FieldValue.serverTimestamp(),
    };
  }
}
