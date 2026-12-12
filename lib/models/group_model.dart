import 'package:cloud_firestore/cloud_firestore.dart';

enum GroupRole { owner, admin, member }

class GroupModel {
  final String id;
  final String name;
  final String description;
  final String avatarUrl;
  final String createdBy;
  final DateTime createdAt;
  final List<String> members;
  final List<String> admins;
  final bool onlyAdminsCanSend;
  final bool isCommunity;
  final String? communityId;
  final List<String> linkedGroupIds;
  final String lastMessage;
  final String lastMessageSender;
  final DateTime? lastMessageTime;

  const GroupModel({
    required this.id,
    required this.name,
    this.description = '',
    this.avatarUrl = '',
    required this.createdBy,
    required this.createdAt,
    required this.members,
    required this.admins,
    this.onlyAdminsCanSend = false,
    this.isCommunity = false,
    this.communityId,
    this.linkedGroupIds = const [],
    this.lastMessage = '',
    this.lastMessageSender = '',
    this.lastMessageTime,
  });

  bool isOwner(String uid) => createdBy == uid;

  bool isAdmin(String uid) => createdBy == uid || admins.contains(uid);

  bool canSendMessage(String uid) {
    if (!members.contains(uid)) return false;
    if (onlyAdminsCanSend) return isAdmin(uid);
    return true;
  }

  GroupRole roleOf(String uid) {
    if (isOwner(uid)) return GroupRole.owner;
    if (admins.contains(uid)) return GroupRole.admin;
    return GroupRole.member;
  }

  factory GroupModel.fromDoc(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    return GroupModel(
      id: doc.id,
      name: (data['name'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      avatarUrl: (data['avatarUrl'] ?? '').toString(),
      createdBy: (data['createdBy'] ?? '').toString(),
      createdAt: _parseTimestamp(data['createdAt']) ?? DateTime.now(),
      members: _parseStringList(data['members']),
      admins: _parseStringList(data['admins']),
      onlyAdminsCanSend: data['onlyAdminsCanSend'] == true,
      isCommunity: data['isCommunity'] == true,
      communityId: data['communityId']?.toString(),
      linkedGroupIds: _parseStringList(data['linkedGroupIds']),
      lastMessage: (data['lastMessage'] ?? '').toString(),
      lastMessageSender: (data['lastMessageSender'] ?? '').toString(),
      lastMessageTime: _parseTimestamp(data['lastMessageTime']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'avatarUrl': avatarUrl,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'members': members,
      'admins': admins,
      'onlyAdminsCanSend': onlyAdminsCanSend,
      'isCommunity': isCommunity,
      'communityId': communityId,
      'linkedGroupIds': linkedGroupIds,
      'lastMessage': lastMessage,
      'lastMessageSender': lastMessageSender,
      'lastMessageTime': lastMessageTime != null
          ? Timestamp.fromDate(lastMessageTime!)
          : FieldValue.serverTimestamp(),
    };
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static List<String> _parseStringList(dynamic value) {
    if (value is Iterable) {
      return value.map((e) => e.toString()).toList();
    }
    return const [];
  }
}

class GroupMessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final String type; // text | image | audio | system
  final String? mediaUrl;
  final DateTime createdAt;

  const GroupMessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.type = 'text',
    this.mediaUrl,
    required this.createdAt,
  });

  factory GroupMessageModel.fromDoc(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    final ts = data['createdAt'];
    return GroupMessageModel(
      id: doc.id,
      senderId: (data['senderId'] ?? '').toString(),
      senderName: (data['senderName'] ?? 'مستخدم').toString(),
      text: (data['text'] ?? '').toString(),
      type: (data['type'] ?? 'text').toString(),
      mediaUrl: data['mediaUrl']?.toString(),
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
    );
  }
}
