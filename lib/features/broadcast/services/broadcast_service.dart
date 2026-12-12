import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/broadcast_item.dart';

typedef BroadcastList = List<BroadcastItem>;

class BroadcastService {
  BroadcastService._();
  static final BroadcastService instance = BroadcastService._();

  static const String collectionName = 'broadcast_bar_items';

  /// الأرقام الأربعة المعتمدة حصراً لإدارة شريط الإعلانات والتنبيهات العلوي فقط
  static const Set<String> authorizedPhones = <String>{
    '+967777359762',
    '+967770487576',
    '+601169121455',
    '+967779177577',
  };

  CollectionReference get _collection =>
      FirebaseFirestore.instance.collection(collectionName);

  String _normalizePhone(String? raw) {
    if (raw == null) return '';
    return raw.replaceAll(RegExp(r'\s+'), '').trim();
  }

  /// التحقق الفوري من أن المستخدم الحالي موثق برقم هاتف ضمن الأرقام الأربعة المعتمدة
  bool isAuthorizedPublisher([User? user]) {
    final User? current = user ?? FirebaseAuth.instance.currentUser;
    if (current == null) return false;
    final String phone = _normalizePhone(current.phoneNumber);
    if (phone.isEmpty) return false;
    return authorizedPhones.contains(phone);
  }

  /// بث تفاعلي لحالة الصلاحية يتحدث تلقائياً عند تسجيل الدخول أو الخروج
  Stream<bool> watchIsAuthorizedPublisher() {
    return FirebaseAuth.instance
        .authStateChanges()
        .map((User? user) => isAuthorizedPublisher(user));
  }

  Stream<BroadcastList> _mapSafeStream(Stream<QuerySnapshot> source) {
    final transformer =
        StreamTransformer<QuerySnapshot, BroadcastList>.fromHandlers(
      handleData: (QuerySnapshot snapshot, EventSink<BroadcastList> sink) {
        final BroadcastList items = snapshot.docs
            .map((QueryDocumentSnapshot doc) => BroadcastItem.fromFirestore(doc))
            .toList();
        sink.add(items);
      },
      handleError: (
        Object error,
        StackTrace stackTrace,
        EventSink<BroadcastList> sink,
      ) {
        sink.add(const <BroadcastItem>[]);
      },
    );
    return source.transform(transformer);
  }

  /// بث الإعلانات النشطة للعرض في الشريط العلوي للبوابات
  Stream<BroadcastList> watchActiveBroadcasts() {
    final Stream<QuerySnapshot> queryStream = _collection
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots();
    return _mapSafeStream(queryStream);
  }

  /// بث جميع الإعلانات (النشطة والموقفة) للوحة الإدارة فقط
  Stream<BroadcastList> watchAllBroadcastsForAdmin() {
    if (!isAuthorizedPublisher()) {
      return Stream<BroadcastList>.value(const <BroadcastItem>[]);
    }
    final Stream<QuerySnapshot> queryStream = _collection
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots();
    return _mapSafeStream(queryStream);
  }

  void _ensureAuthorized() {
    if (!isAuthorizedPublisher()) {
      throw StateError('غير مصرح لك بتنفيذ هذه العملية.');
    }
  }

  Future<void> createBroadcast({
    required BroadcastCategory category,
    required String title,
    required String body,
    bool isActive = true,
  }) async {
    _ensureAuthorized();
    final String phone =
        _normalizePhone(FirebaseAuth.instance.currentUser?.phoneNumber);

    final BroadcastItem item = BroadcastItem(
      id: '',
      category: category,
      title: title,
      body: body,
      isActive: isActive,
      createdByPhone: phone,
      createdAt: DateTime.now(),
    );

    await _collection.add(item.toFirestore());
  }

  Future<void> updateBroadcast({
    required String id,
    required BroadcastCategory category,
    required String title,
    required String body,
    required bool isActive,
  }) async {
    _ensureAuthorized();
    await _collection.doc(id).update(<String, dynamic>{
      'category': category.key,
      'title': title.trim(),
      'body': body.trim(),
      'isActive': isActive,
    });
  }

  Future<void> toggleActive({
    required String id,
    required bool isActive,
  }) async {
    _ensureAuthorized();
    await _collection.doc(id).update(<String, dynamic>{
      'isActive': isActive,
    });
  }

  Future<void> deleteBroadcast(String id) async {
    _ensureAuthorized();
    await _collection.doc(id).delete();
  }
}
