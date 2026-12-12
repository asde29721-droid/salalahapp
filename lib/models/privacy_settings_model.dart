import 'package:cloud_firestore/cloud_firestore.dart';

enum PrivacyAudience { everyone, contacts, nobody }

class PrivacySettingsModel {
  final PrivacyAudience lastSeen;
  final PrivacyAudience profilePhoto;
  final PrivacyAudience about;
  final PrivacyAudience groupAdd;
  final bool readReceipts;
  final bool appLockEnabled;
  final List<String> blockedUsers;
  final DateTime? updatedAt;

  const PrivacySettingsModel({
    this.lastSeen = PrivacyAudience.everyone,
    this.profilePhoto = PrivacyAudience.everyone,
    this.about = PrivacyAudience.everyone,
    this.groupAdd = PrivacyAudience.everyone,
    this.readReceipts = true,
    this.appLockEnabled = false,
    this.blockedUsers = const [],
    this.updatedAt,
  });

  factory PrivacySettingsModel.fromUserDoc(DocumentSnapshot doc) {
    final raw = doc.data();
    final userData = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    final rawPrivacy = userData['privacySettings'];
    final data =
        rawPrivacy is Map<String, dynamic> ? rawPrivacy : <String, dynamic>{};

    return PrivacySettingsModel(
      lastSeen: _parseAudience(data['lastSeen']),
      profilePhoto: _parseAudience(data['profilePhoto']),
      about: _parseAudience(data['about']),
      groupAdd: _parseAudience(data['groupAdd']),
      readReceipts: data['readReceipts'] != false,
      appLockEnabled: data['appLockEnabled'] == true,
      blockedUsers: _parseStringList(userData['blockedUsers']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toPrivacyMap() {
    return {
      'lastSeen': lastSeen.name,
      'profilePhoto': profilePhoto.name,
      'about': about.name,
      'groupAdd': groupAdd.name,
      'readReceipts': readReceipts,
      'appLockEnabled': appLockEnabled,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  PrivacySettingsModel copyWith({
    PrivacyAudience? lastSeen,
    PrivacyAudience? profilePhoto,
    PrivacyAudience? about,
    PrivacyAudience? groupAdd,
    bool? readReceipts,
    bool? appLockEnabled,
    List<String>? blockedUsers,
  }) {
    return PrivacySettingsModel(
      lastSeen: lastSeen ?? this.lastSeen,
      profilePhoto: profilePhoto ?? this.profilePhoto,
      about: about ?? this.about,
      groupAdd: groupAdd ?? this.groupAdd,
      readReceipts: readReceipts ?? this.readReceipts,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      blockedUsers: blockedUsers ?? this.blockedUsers,
      updatedAt: updatedAt,
    );
  }

  static String audienceLabel(PrivacyAudience audience) {
    switch (audience) {
      case PrivacyAudience.everyone:
        return 'الكل';
      case PrivacyAudience.contacts:
        return 'جهات الاتصال';
      case PrivacyAudience.nobody:
        return 'لا أحد';
    }
  }

  static PrivacyAudience _parseAudience(dynamic value) {
    final text = value?.toString() ?? '';
    for (final item in PrivacyAudience.values) {
      if (item.name == text) return item;
    }
    return PrivacyAudience.everyone;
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
