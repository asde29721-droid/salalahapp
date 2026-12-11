import 'package:flutter/material.dart';

class AdCategory {
  final String id;
  final String label;
  final IconData icon;

  const AdCategory(this.id, this.label, this.icon);
}

class AdItem {
  final String title;
  final String subtitle;
  final String location;
  final String category;
  final String phone;
  final String whatsapp;
  final int views;
  final bool featured;

  const AdItem({
    required this.title,
    required this.subtitle,
    required this.location,
    required this.category,
    required this.phone,
    required this.whatsapp,
    required this.views,
    required this.featured,
  });

  factory AdItem.fromMap(Map<String, dynamic> map) {
    return AdItem(
      title: '${map['title'] ?? ''}',
      subtitle: '${map['subtitle'] ?? ''}',
      location: '${map['location'] ?? 'حضرموت'}',
      category: '${map['category'] ?? 'services'}',
      phone: '${map['phone'] ?? '+601169121455'}',
      whatsapp: '${map['whatsapp'] ?? '601169121455'}',
      views: (map['views'] is num) ? (map['views'] as num).toInt() : 0,
      featured: map['featured'] == true,
    );
  }
}

class SalalahAdsCatalog {
  static const String ownerWhatsapp = '601169121455';

  static const List<AdCategory> categories = [
    AdCategory('real_estate', 'عقارات وأراضي', Icons.home_work_outlined),
    AdCategory('cars', 'سيارات ومعدات', Icons.directions_car_outlined),
    AdCategory('services', 'خدمات تجارية', Icons.business_center_outlined),
    AdCategory('building', 'مواد بناء', Icons.construction_outlined),
    AdCategory('food', 'أغذية وتوريدات', Icons.local_shipping_outlined),
  ];

  static const List<AdItem> sampleAds = [
    AdItem(
      title: 'مجموعة صلالة للتجارة والتوريدات الغذائية',
      subtitle: 'توريد المواد الغذائية والسلع الاستهلاكية بالجملة',
      location: 'المكلا - حضرموت',
      category: 'food',
      phone: '+601169121455',
      whatsapp: '601169121455',
      views: 4200,
      featured: true,
    ),
    AdItem(
      title: 'معرض النخبة للسيارات والمعدات الثقيلة',
      subtitle: 'استيراد وبيع الشاحنات والسيارات التجارية بأسعار منافسة',
      location: 'حضرموت - عدن',
      category: 'cars',
      phone: '+601169121455',
      whatsapp: '601169121455',
      views: 2850,
      featured: true,
    ),
    AdItem(
      title: 'مؤسسة صلالة للمقاولات ومواد البناء',
      subtitle: 'توريد الحديد والأسمنت وتنفيذ المشاريع التجارية',
      location: 'غيل باوزير - المكلا',
      category: 'building',
      phone: '+601169121455',
      whatsapp: '601169121455',
      views: 1940,
      featured: false,
    ),
  ];
}
