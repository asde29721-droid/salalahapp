import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum BroadcastCategory {
  urgent,
  alert,
  congrats,
  notice,
  note,
}

extension BroadcastCategoryX on BroadcastCategory {
  String get key {
    switch (this) {
      case BroadcastCategory.urgent:
        return 'urgent';
      case BroadcastCategory.alert:
        return 'alert';
      case BroadcastCategory.congrats:
        return 'congrats';
      case BroadcastCategory.notice:
        return 'notice';
      case BroadcastCategory.note:
        return 'note';
    }
  }

  String get labelAr {
    switch (this) {
      case BroadcastCategory.urgent:
        return 'عاجل';
      case BroadcastCategory.alert:
        return 'تنبيه';
      case BroadcastCategory.congrats:
        return 'تهنئة';
      case BroadcastCategory.notice:
        return 'تنويه';
      case BroadcastCategory.note:
        return 'ملاحظة';
    }
  }

  Color get badgeColor {
    switch (this) {
      case BroadcastCategory.urgent:
        return const Color(0xFFDC2626);
      case BroadcastCategory.alert:
        return const Color(0xFFD97706);
      case BroadcastCategory.congrats:
        return const Color(0xFF10B981);
      case BroadcastCategory.notice:
        return const Color(0xFF2563EB);
      case BroadcastCategory.note:
        return const Color(0xFFD4AF37);
    }
  }

  IconData get icon {
    switch (this) {
      case BroadcastCategory.urgent:
        return Icons.campaign_rounded;
      case BroadcastCategory.alert:
        return Icons.notifications_active_rounded;
      case BroadcastCategory.congrats:
        return Icons.celebration_rounded;
      case BroadcastCategory.notice:
        return Icons.info_rounded;
      case BroadcastCategory.note:
        return Icons.sticky_note_2_rounded;
    }
  }

  static BroadcastCategory fromKey(String? raw) {
    switch (raw) {
      case 'urgent':
        return BroadcastCategory.urgent;
      case 'alert':
        return BroadcastCategory.alert;
      case 'congrats':
        return BroadcastCategory.congrats;
      case 'notice':
        return BroadcastCategory.notice;
      case 'note':
      default:
        return BroadcastCategory.note;
    }
  }
}

class BroadcastItem {
  final String id;
  final BroadcastCategory category;
  final String title;
  final String body;
  final bool isActive;
  final String createdByPhone;
  final DateTime createdAt;

  const BroadcastItem({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.isActive,
    required this.createdByPhone,
    required this.createdAt,
  });

  factory BroadcastItem.fromFirestore(DocumentSnapshot doc) {
    final Object? rawData = doc.data();
    final Map<String, dynamic> data =
        rawData is Map<String, dynamic> ? rawData : <String, dynamic>{};
    final dynamic rawTimestamp = data['createdAt'];
    final DateTime parsedDate = rawTimestamp is Timestamp
        ? rawTimestamp.toDate()
        : DateTime.now();

    return BroadcastItem(
      id: doc.id,
      category: BroadcastCategoryX.fromKey(data['category'] as String?),
      title: (data['title'] as String? ?? '').trim(),
      body: (data['body'] as String? ?? '').trim(),
      isActive: data['isActive'] as bool? ?? true,
      createdByPhone: (data['createdByPhone'] as String? ?? '').trim(),
      createdAt: parsedDate,
    );
  }

  Map<String, dynamic> toFirestore() {
    return <String, dynamic>{
      'category': category.key,
      'title': title.trim(),
      'body': body.trim(),
      'isActive': isActive,
      'createdByPhone': createdByPhone,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
