import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:salalahapp/core/phone_utils.dart';

class SyncedContact {
  const SyncedContact({
    required this.uid,
    required this.localName,
    required this.remoteName,
    required this.phoneNormalized,
    required this.email,
  });

  final String uid;
  final String localName;
  final String remoteName;
  final String phoneNormalized;
  final String email;

  /// الاسم المعروض: اسم جهة الاتصال في جوالك أولاً (مثل واتساب)
  String get displayName => localName.isNotEmpty ? localName : remoteName;
}

class ContactsSyncService {
  ContactsSyncService._internal();
  static final ContactsSyncService instance = ContactsSyncService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// ذاكرة مؤقتة لأسماء جهات الاتصال حسب معرف المستخدم (uid -> الاسم في جوالك)
  final Map<String, String> _uidToLocalName = {};
  List<SyncedContact> _cachedContacts = const [];

  List<SyncedContact> get cachedContacts => _cachedContacts;

  /// استرجاع الاسم المحفوظ في جوالك لمستخدم معين (إن وجد)
  String resolveDisplayName({
    required String uid,
    required String fallbackName,
  }) {
    final local = _uidToLocalName[uid];
    if (local != null && local.trim().isNotEmpty) {
      return local.trim();
    }
    return fallbackName;
  }

  /// مزامنة جهات الاتصال من الجوال ومطابقتها مع المسجلين في صلالة شات
  Future<List<SyncedContact>> syncContacts({
    String defaultCountryCode = PhoneUtils.defaultCountryCode,
  }) async {
    final bool hasPermission =
        await FlutterContacts.requestPermission(readonly: true);
    if (!hasPermission) {
      return _cachedContacts;
    }

    final List<Contact> deviceContacts =
        await FlutterContacts.getContacts(withProperties: true);

    final Map<String, String> phoneToLocalName = {};
    for (final contact in deviceContacts) {
      final String name = contact.displayName.trim();
      for (final phone in contact.phones) {
        final String normalized = PhoneUtils.normalize(
          phone.number,
          countryCode: defaultCountryCode,
        );
        if (normalized.length >= 9 &&
            !phoneToLocalName.containsKey(normalized)) {
          phoneToLocalName[normalized] = name;
        }
      }
    }

    if (phoneToLocalName.isEmpty) {
      _cachedContacts = const [];
      return _cachedContacts;
    }

    final String? currentUid = _auth.currentUser?.uid;
    final List<String> allPhones = phoneToLocalName.keys.toList();
    final List<SyncedContact> matched = [];

    // الاستعلام على دفعات (30 رقماً في كل دفعة وفق حد Firestore الرسمي)
    const int chunkSize = 30;
    for (int i = 0; i < allPhones.length; i += chunkSize) {
      final int end =
          (i + chunkSize < allPhones.length) ? i + chunkSize : allPhones.length;
      final List<String> chunk = allPhones.sublist(i, end);

      final query = await _firestore
          .collection('users')
          .where('phoneNormalized', whereIn: chunk)
          .get();

      for (final doc in query.docs) {
        if (doc.id == currentUid) continue;
        final data = doc.data();
        final String phoneNorm =
            (data['phoneNormalized'] as String?)?.trim() ?? '';
        final String remoteName =
            (data['name'] as String?)?.trim() ?? 'مستخدم صلالة';
        final String email = (data['email'] as String?)?.trim() ?? '';
        final String localName = phoneToLocalName[phoneNorm] ?? '';

        if (localName.isNotEmpty) {
          _uidToLocalName[doc.id] = localName;
        }

        matched.add(
          SyncedContact(
            uid: doc.id,
            localName: localName,
            remoteName: remoteName,
            phoneNormalized: phoneNorm,
            email: email,
          ),
        );
      }
    }

    matched.sort((a, b) => a.displayName.compareTo(b.displayName));
    _cachedContacts = matched;
    return matched;
  }
}
