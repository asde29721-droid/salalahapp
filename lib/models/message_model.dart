import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String id;
  final String senderId;
  final String senderEmail;
  final String receiverId;
  final String receiverEmail;
  final String message;
  final String type;
  final String? mediaUrl;
  final bool isRead;
  final bool isDeleted;
  final bool isEdited;
  final DateTime? editedAt;
  final Map<String, String> reactions;
  final List<String> deletedFor;
  final String? replyToId;
  final String? replyToText;
  final String? replyToSender;
  final bool isForwarded;
  final bool isPinned;
  final DateTime? pinnedAt;
  final String? pinnedBy;
  final List<String> starredBy;
  final DateTime? timestamp;

  const MessageModel({
    required this.id,
    required this.senderId,
    required this.senderEmail,
    required this.receiverId,
    required this.receiverEmail,
    required this.message,
    this.type = 'text',
    this.mediaUrl,
    this.isRead = false,
    this.isDeleted = false,
    this.isEdited = false,
    this.editedAt,
    this.reactions = const {},
    this.deletedFor = const [],
    this.replyToId,
    this.replyToText,
    this.replyToSender,
    this.isForwarded = false,
    this.isPinned = false,
    this.pinnedAt,
    this.pinnedBy,
    this.starredBy = const [],
    this.timestamp,
  });

  bool isDeletedForUser(String userId) {
    if (userId.isEmpty) return false;
    return deletedFor.contains(userId);
  }

  bool isStarredByUser(String userId) {
    if (userId.isEmpty) return false;
    return starredBy.contains(userId);
  }

  factory MessageModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? const {};
    final rawTimestamp = data['timestamp'];
    final rawEditedAt = data['editedAt'];
    final rawPinnedAt = data['pinnedAt'];

    final rawReactions = data['reactions'];
    final parsedReactions = <String, String>{};
    if (rawReactions is Map) {
      rawReactions.forEach((key, value) {
        if (key != null && value is String && value.isNotEmpty) {
          parsedReactions[key.toString()] = value;
        }
      });
    }

    final rawDeletedFor = data['deletedFor'];
    final parsedDeletedFor = rawDeletedFor is List
        ? rawDeletedFor.map((e) => e.toString()).toList()
        : const <String>[];

    final rawStarredBy = data['starredBy'];
    final parsedStarredBy = rawStarredBy is List
        ? rawStarredBy.map((e) => e.toString()).toList()
        : const <String>[];

    return MessageModel(
      id: doc.id,
      senderId: (data['senderId'] as String?) ?? '',
      senderEmail: (data['senderEmail'] as String?) ?? '',
      receiverId: (data['receiverId'] as String?) ?? '',
      receiverEmail: (data['receiverEmail'] as String?) ?? '',
      message: (data['message'] as String?) ?? '',
      type: (data['type'] as String?) ?? 'text',
      mediaUrl: data['mediaUrl'] as String?,
      isRead: data['isRead'] == true,
      isDeleted: data['isDeleted'] == true,
      isEdited: data['isEdited'] == true,
      editedAt: rawEditedAt is Timestamp ? rawEditedAt.toDate() : null,
      reactions: parsedReactions,
      deletedFor: parsedDeletedFor,
      replyToId: data['replyToId'] as String?,
      replyToText: data['replyToText'] as String?,
      replyToSender: data['replyToSender'] as String?,
      isForwarded: data['isForwarded'] == true,
      isPinned: data['isPinned'] == true,
      pinnedAt: rawPinnedAt is Timestamp ? rawPinnedAt.toDate() : null,
      pinnedBy: data['pinnedBy'] as String?,
      starredBy: parsedStarredBy,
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
      if (mediaUrl != null) 'mediaUrl': mediaUrl,
      'isRead': isRead,
      'isDeleted': isDeleted,
      'isEdited': isEdited,
      if (editedAt != null) 'editedAt': Timestamp.fromDate(editedAt!),
      if (reactions.isNotEmpty) 'reactions': reactions,
      if (deletedFor.isNotEmpty) 'deletedFor': deletedFor,
      if (replyToId != null) 'replyToId': replyToId,
      if (replyToText != null) 'replyToText': replyToText,
      if (replyToSender != null) 'replyToSender': replyToSender,
      'isForwarded': isForwarded,
      'isPinned': isPinned,
      if (pinnedAt != null) 'pinnedAt': Timestamp.fromDate(pinnedAt!),
      if (pinnedBy != null) 'pinnedBy': pinnedBy,
      if (starredBy.isNotEmpty) 'starredBy': starredBy,
      'timestamp': timestamp != null
          ? Timestamp.fromDate(timestamp!)
          : FieldValue.serverTimestamp(),
    };
  }
}
