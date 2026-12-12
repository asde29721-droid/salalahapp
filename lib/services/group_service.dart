import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/group_model.dart';

class GroupService {
  GroupService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference> get _groupsRef =>
      _firestore.collection('groups');

  String? get currentUid => _auth.currentUser?.uid;

  /// بث مباشر لكل المجموعات أو المجتمعات التي ينتمي إليها المستخدم
  Stream<List<GroupModel>> watchMyGroups({bool onlyCommunities = false}) {
    final uid = currentUid;
    if (uid == null) return Stream.value(const []);

    return _groupsRef
        .where('members', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map(GroupModel.fromDoc)
          .where((g) => onlyCommunities ? g.isCommunity : !g.isCommunity)
          .toList();
      list.sort((a, b) {
        final ta = a.lastMessageTime ?? a.createdAt;
        final tb = b.lastMessageTime ?? b.createdAt;
        return tb.compareTo(ta);
      });
      return list;
    });
  }

  /// بث مباشر لبيانات مجموعة واحدة
  Stream<GroupModel?> watchGroup(String groupId) {
    return _groupsRef.doc(groupId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return GroupModel.fromDoc(doc);
    });
  }

  /// إنشاء مجموعة جديدة أو مجتمع جديد (مع رسالة نظام ترحيبية)
  Future<String> createGroup({
    required String name,
    String description = '',
    List<String> memberIds = const [],
    bool onlyAdminsCanSend = false,
    bool isCommunity = false,
    String? communityId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('يجب تسجيل الدخول أولاً لإنشاء مجموعة.');
    }

    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw ArgumentError('اسم المجموعة مطلوب.');
    }

    final allMembers = <String>{user.uid, ...memberIds}.toList();
    final creatorName =
        (user.displayName?.trim().isNotEmpty == true) ? user.displayName!.trim() : 'المشرف';

    final docRef = _groupsRef.doc();
    final initialText = isCommunity
        ? 'تم إنشاء مجتمع "$cleanName" بواسطة $creatorName'
        : 'تم إنشاء مجموعة "$cleanName" بواسطة $creatorName';

    final batch = _firestore.batch();
    batch.set(docRef, {
      'name': cleanName,
      'description': description.trim(),
      'avatarUrl': '',
      'createdBy': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
      'members': allMembers,
      'admins': [user.uid],
      'onlyAdminsCanSend': isCommunity ? true : onlyAdminsCanSend,
      'isCommunity': isCommunity,
      'communityId': communityId,
      'linkedGroupIds': <String>[],
      'lastMessage': initialText,
      'lastMessageSender': creatorName,
      'lastMessageTime': FieldValue.serverTimestamp(),
    });

    final msgRef = docRef.collection('messages').doc();
    batch.set(msgRef, {
      'senderId': 'system',
      'senderName': 'النظام',
      'text': initialText,
      'type': 'system',
      'mediaUrl': null,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    return docRef.id;
  }

  /// بث رسائل المجموعة بالترتيب الزمني
  Stream<List<GroupMessageModel>> watchMessages(String groupId) {
    return _groupsRef
        .doc(groupId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .limitToLast(150)
        .snapshots()
        .map((snap) => snap.docs.map(GroupMessageModel.fromDoc).toList());
  }

  /// إرسال رسالة داخل المجموعة مع التحقق من الصلاحيات
  Future<void> sendMessage({
    required GroupModel group,
    required String text,
    String type = 'text',
    String? mediaUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('يجب تسجيل الدخول.');
    if (!group.canSendMessage(user.uid)) {
      throw StateError('الإرسال في هذه المجموعة مقتصر على المشرفين فقط.');
    }

    final cleanText = text.trim();
    if (cleanText.isEmpty && (mediaUrl == null || mediaUrl.isEmpty)) return;

    final senderName = await _resolveSenderName(user);
    final groupRef = _groupsRef.doc(group.id);
    final msgRef = groupRef.collection('messages').doc();

    final batch = _firestore.batch();
    batch.set(msgRef, {
      'senderId': user.uid,
      'senderName': senderName,
      'text': cleanText,
      'type': type,
      'mediaUrl': mediaUrl,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(groupRef, {
      'lastMessage': cleanText.isNotEmpty ? cleanText : 'مرفق وسائط',
      'lastMessageSender': senderName,
      'lastMessageTime': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  /// إضافة عضو جديد للمجموعة
  Future<void> addMember(String groupId, String memberUid) async {
    await _groupsRef.doc(groupId).update({
      'members': FieldValue.arrayUnion([memberUid]),
    });
  }

  /// إزالة عضو من المجموعة (وسحب صلاحية الإشراف إن وجدت)
  Future<void> removeMember(String groupId, String memberUid) async {
    await _groupsRef.doc(groupId).update({
      'members': FieldValue.arrayRemove([memberUid]),
      'admins': FieldValue.arrayRemove([memberUid]),
    });
  }

  /// ترقية عضو إلى مشرف أو إلغاء إشرافه
  Future<void> setAdminRole(String groupId, String memberUid, bool isAdmin) async {
    await _groupsRef.doc(groupId).update({
      'admins': isAdmin
          ? FieldValue.arrayUnion([memberUid])
          : FieldValue.arrayRemove([memberUid]),
    });
  }

  /// تبديل وضع "المشرفون فقط يمكنهم الإرسال" (مثل قنوات وإعلانات واتساب)
  Future<void> toggleOnlyAdminsCanSend(String groupId, bool value) async {
    await _groupsRef.doc(groupId).update({
      'onlyAdminsCanSend': value,
    });
  }

  /// تحديث اسم ووصف المجموعة
  Future<void> updateGroupInfo({
    required String groupId,
    required String name,
    required String description,
  }) async {
    await _groupsRef.doc(groupId).update({
      'name': name.trim(),
      'description': description.trim(),
    });
  }

  /// مغادرة المجموعة
  Future<void> leaveGroup(String groupId) async {
    final uid = currentUid;
    if (uid == null) return;
    await removeMember(groupId, uid);
  }

  Future<String> _resolveSenderName(User user) async {
    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      final name = doc.data()?['name']?.toString().trim();
      if (name != null && name.isNotEmpty) return name;
    } catch (_) {}
    if (user.displayName?.trim().isNotEmpty == true) {
      return user.displayName!.trim();
    }
    return user.phoneNumber ?? user.email ?? 'عضو';
  }
}
