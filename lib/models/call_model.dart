import 'package:cloud_firestore/cloud_firestore.dart';

enum CallType { audio, video }

enum CallStatus { ringing, accepted, rejected, ended, missed }

class CallModel {
  final String callId;
  final String callerId;
  final String callerName;
  final String callerPhotoUrl;
  final String receiverId;
  final String receiverName;
  final String receiverPhotoUrl;
  final List<String> participants;
  final CallType type;
  final CallStatus status;
  final DateTime? createdAt;
  final DateTime? endedAt;

  const CallModel({
    required this.callId,
    required this.callerId,
    required this.callerName,
    this.callerPhotoUrl = '',
    required this.receiverId,
    required this.receiverName,
    this.receiverPhotoUrl = '',
    required this.participants,
    required this.type,
    required this.status,
    this.createdAt,
    this.endedAt,
  });

  factory CallModel.fromDoc(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};

    return CallModel(
      callId: doc.id,
      callerId: (data['callerId'] ?? '').toString(),
      callerName: (data['callerName'] ?? 'مستخدم').toString(),
      callerPhotoUrl: (data['callerPhotoUrl'] ?? '').toString(),
      receiverId: (data['receiverId'] ?? '').toString(),
      receiverName: (data['receiverName'] ?? 'مستخدم').toString(),
      receiverPhotoUrl: (data['receiverPhotoUrl'] ?? '').toString(),
      participants: _parseStringList(data['participants']),
      type: data['type'] == 'video' ? CallType.video : CallType.audio,
      status: _parseStatus(data['status']),
      createdAt: _parseTimestamp(data['createdAt']),
      endedAt: _parseTimestamp(data['endedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'callId': callId,
      'callerId': callerId,
      'callerName': callerName,
      'callerPhotoUrl': callerPhotoUrl,
      'receiverId': receiverId,
      'receiverName': receiverName,
      'receiverPhotoUrl': receiverPhotoUrl,
      'participants': participants,
      'type': type.name,
      'status': status.name,
      'createdAt': FieldValue.serverTimestamp(),
      'endedAt': endedAt != null ? Timestamp.fromDate(endedAt!) : null,
    };
  }

  bool isOutgoing(String currentUid) => callerId == currentUid;

  String typeLabel() =>
      type == CallType.video ? 'مكالمة فيديو' : 'مكالمة صوتية';

  String historyLabel(String currentUid) {
    if (status == CallStatus.missed && !isOutgoing(currentUid)) {
      return 'مكالمة فائتة';
    }
    return isOutgoing(currentUid) ? 'مكالمة صادرة' : 'مكالمة واردة';
  }

  static CallStatus _parseStatus(dynamic value) {
    final text = value?.toString() ?? '';
    for (final item in CallStatus.values) {
      if (item.name == text) return item;
    }
    return CallStatus.ringing;
  }

  static List<String> _parseStringList(dynamic value) {
    if (value is Iterable) {
      return value.map((e) => e.toString()).toList();
    }
    return const [];
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
