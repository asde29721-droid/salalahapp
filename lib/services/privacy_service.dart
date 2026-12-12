import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/privacy_settings_model.dart';

class PrivacyService {
  PrivacyService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String? get currentUid => _auth.currentUser?.uid;

  DocumentReference? get _myUserDoc {
    final uid = currentUid;
    if (uid == null) return null;
    return _firestore.collection('users').doc(uid);
  }

  /// بث مباشر لإعدادات الخصوصية وقائمة المحظورين للمستخدم الحالي
  Stream<PrivacySettingsModel> watchMyPrivacy() {
    final docRef = _myUserDoc;
    if (docRef == null) {
      return Stream.value(const PrivacySettingsModel());
    }
    return docRef.snapshots().map(PrivacySettingsModel.fromUserDoc);
  }

  /// حفظ تحديثات الخصوصية مع دمج آمن في مستند المستخدم
  Future<void> savePrivacySettings(PrivacySettingsModel settings) async {
    final docRef = _myUserDoc;
    if (docRef == null) {
      throw StateError('يجب تسجيل الدخول أولاً.');
    }
    await docRef.set(
      {'privacySettings': settings.toPrivacyMap()},
      SetOptions(merge: true),
    );
  }

  /// حظر مستخدم
  Future<void> blockUser(String targetUid) async {
    final docRef = _myUserDoc;
    if (docRef == null || targetUid == currentUid) return;
    await docRef.set(
      {
        'blockedUsers': FieldValue.arrayUnion([targetUid]),
      },
      SetOptions(merge: true),
    );
  }

  /// إلغاء حظر مستخدم
  Future<void> unblockUser(String targetUid) async {
    final docRef = _myUserDoc;
    if (docRef == null) return;
    await docRef.set(
      {
        'blockedUsers': FieldValue.arrayRemove([targetUid]),
      },
      SetOptions(merge: true),
    );
  }

  /// التحقق مما إذا كان مستخدم معين محظوراً
  Future<bool> isBlocked(String targetUid) async {
    final docRef = _myUserDoc;
    if (docRef == null) return false;
    final snap = await docRef.get();
    final model = PrivacySettingsModel.fromUserDoc(snap);
    return model.blockedUsers.contains(targetUid);
  }
}
