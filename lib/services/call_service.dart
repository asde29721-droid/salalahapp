import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/call_model.dart';

class CallService {
  CallService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String? get currentUid => _auth.currentUser?.uid;

  CollectionReference get _callsRef => _firestore.collection('calls');

  /// بدء مكالمة صوتية أو مكالمة فيديو جديدة
  Future<CallModel> startCall({
    required String callerName,
    String callerPhotoUrl = '',
    required String receiverId,
    required String receiverName,
    String receiverPhotoUrl = '',
    required CallType type,
  }) async {
    final uid = currentUid;
    if (uid == null) {
      throw StateError('يجب تسجيل الدخول أولاً.');
    }

    final docRef = _callsRef.doc();
    final call = CallModel(
      callId: docRef.id,
      callerId: uid,
      callerName: callerName,
      callerPhotoUrl: callerPhotoUrl,
      receiverId: receiverId,
      receiverName: receiverName,
      receiverPhotoUrl: receiverPhotoUrl,
      participants: [uid, receiverId],
      type: type,
      status: CallStatus.ringing,
    );

    await docRef.set(call.toMap());
    return call;
  }

  /// متابعة حالة مكالمة محددة بشكل فوري
  Stream<CallModel?> watchCall(String callId) {
    return _callsRef.doc(callId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return CallModel.fromDoc(doc);
    });
  }

  /// الاستماع للمكالمات الواردة التي ترنّ حالياً
  Stream<CallModel?> watchIncomingCall() {
    final uid = currentUid;
    if (uid == null) return Stream.value(null);

    return _callsRef
        .where('receiverId', isEqualTo: uid)
        .where('status', isEqualTo: CallStatus.ringing.name)
        .snapshots()
        .map((snap) {
      if (snap.docs.isEmpty) return null;
      final calls = snap.docs.map(CallModel.fromDoc).toList();
      calls.sort((a, b) {
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return calls.first;
    });
  }

  /// سجل المكالمات للمستخدم الحالي (مرتب من الأحدث للأقدم)
  Stream<List<CallModel>> watchCallHistory() {
    final uid = currentUid;
    if (uid == null) return Stream.value(const []);

    return _callsRef
        .where('participants', arrayContains: uid)
        .snapshots()
        .map((snap) {
      final calls = snap.docs.map(CallModel.fromDoc).toList();
      calls.sort((a, b) {
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return calls;
    });
  }

  Future<void> acceptCall(String callId) async {
    await _callsRef.doc(callId).update({'status': CallStatus.accepted.name});
  }

  Future<void> rejectCall(String callId) async {
    await _callsRef.doc(callId).update({
      'status': CallStatus.rejected.name,
      'endedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> endCall(String callId) async {
    await _callsRef.doc(callId).update({
      'status': CallStatus.ended.name,
      'endedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markMissed(String callId) async {
    await _callsRef.doc(callId).update({
      'status': CallStatus.missed.name,
      'endedAt': FieldValue.serverTimestamp(),
    });
  }
}
