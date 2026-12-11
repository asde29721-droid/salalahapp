import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class _AdCategory {
  final String id;
  final String label;
  final IconData icon;
  const _AdCategory(this.id, this.label, this.icon);
}

class _AdItem {
  final String title;
  final String subtitle;
  final String location;
  final String category;
  final String phone;
  final String whatsapp;
  final int views;
  final bool featured;

  const _AdItem({
    required this.title,
    required this.subtitle,
    required this.location,
    required this.category,
    required this.phone,
    required this.whatsapp,
    required this.views,
    required this.featured,
  });

  factory _AdItem.fromMap(Map<String, dynamic> map) {
    return _AdItem(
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

class SalalahAdsScreen extends StatefulWidget {
  const SalalahAdsScreen({super.key});

  @override
  State<SalalahAdsScreen> createState() => _SalalahAdsScreenState();
}

class _SalalahAdsScreenState extends State<SalalahAdsScreen> {
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141820);
  static const Color _gold = Color(0xFFD4AF37);
  static const String _ownerWhatsapp = '601169121455';

  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedCategory = 'all';

  static const _categories = [
    _AdCategory('real_estate', 'عقارات وأراضي', Icons.home_work_outlined),
    _AdCategory('cars', 'سيارات ومعدات', Icons.directions_car_outlined),
    _AdCategory('services', 'خدمات تجارية', Icons.business_center_outlined),
    _AdCategory('building', 'مواد بناء', Icons.construction_outlined),
    _AdCategory('food', 'أغذية وتوريدات', Icons.local_shipping_outlined),
  ];

  static const _sampleAds = [
    _AdItem(
      title: 'مجموعة صلالة للتجارة والتوريدات الغذائية',
      subtitle: 'توريد المواد الغذائية والسلع الاستهلاكية بالجملة',
      location: 'المكلا - حضرموت',
      category: 'food',
      phone: '+601169121455',
      whatsapp: '601169121455',
      views: 4200,
      featured: true,
    ),
    _AdItem(
      title: 'معرض النخبة للسيارات والمعدات الثقيلة',
      subtitle: 'استيراد وبيع الشاحنات والسيارات التجارية بأسعار منافسة',
      location: 'حضرموت - عدن',
      category: 'cars',
      phone: '+601169121455',
      whatsapp: '601169121455',
      views: 2850,
      featured: true,
    ),
    _AdItem(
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

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openWhatsApp(String phoneDigits, String adTitle) async {
    final clean = phoneDigits.replaceAll(RegExp(r'[^0-9]'), '');
    final target = clean.isEmpty ? _ownerWhatsapp : clean;
    final msg = Uri.encodeComponent(
      'مرحباً، أتواصل معكم بخصوص إعلان "$adTitle" عبر منصة إعلانات صلالة.',
    );
    final uri = Uri.parse('https://wa.me/$target?text=$msg');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح واتساب حالياً')),
      );
    }
  }

  Future<void> _makeCall(String phone) async {
    final uri = Uri.parse('tel:${phone.trim()}');
    if (!await launchUrl(uri) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر بدء الاتصال حالياً')),
      );
    }
  }

  Future<void> _showAddAdSheet() async {
    final titleCtrl = TextEditingController();
    final subCtrl = TextEditingController();
    final locCtrl = TextEditingController(text: 'المكلا - حضرموت');
    final phoneCtrl = TextEditingController(text: '+601169121455');
    String cat = 'services';
    bool featured = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: EdgeInsets.only(
                  left: 18,
                  right: 18,
                  top: 18,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'إضافة إعلان تجاري جديد',
                        style: TextStyle(
                          color: _gold,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _sheetField(titleCtrl, 'اسم الشركة أو الإعلان'),
                      const SizedBox(height: 10),
                      _sheetField(subCtrl, 'وصف مختصر للعرض أو الخدمة'),
                      const SizedBox(height: 10),
                      _sheetField(locCtrl, 'المدينة / الموقع'),
                      const SizedBox(height: 10),
                      _sheetField(phoneCtrl, 'رقم الهاتف / واتساب'),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: cat,
                        dropdownColor: _cardDark,
                        style: const TextStyle(color: Colors.white),
                        decoration: _inputDecoration('التصنيف'),
                        items: _categories
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.id,
                                child: Text(c.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheetState(() => cat = v);
                        },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeColor: _gold,
                        title: const Text(
                          'عرض في شريط الإعلانات المميزة',
                          style: TextStyle(color: Colors.white, fontSize: 13.5),
                        ),
                        value: featured,
                        onChanged: (v) => setSheetState(() => featured = v),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _gold,
                          foregroundColor: _bgDark,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          if (titleCtrl.text.trim().isEmpty) return;
                          final cleanWa = phoneCtrl.text
                              .replaceAll(RegExp(r'[^0-9]'), '');
                          await FirebaseFirestore.instance
                              .collection('salalah_ads')
                              .add({
                            'title': titleCtrl.text.trim(),
                            'subtitle': subCtrl.text.trim(),
                            'location': locCtrl.text.trim(),
                            'category': cat,
                            'phone': phoneCtrl.text.trim(),
                            'whatsapp':
                                cleanWa.isEmpty ? _ownerWhatsapp : cleanWa,
                            'views': 1,
                            'featured': featured,
                            'active': true,
                            'createdBy':
                                FirebaseAuth.instance.currentUser?.uid ?? '',
                            'createdAt': FieldValue.serverTimestamp(),
                          });
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: const Text(
                          'نشر الإعلان فوراً',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
      filled: true,
      fillColor: _bgDark,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.white12),
      ),
    );
  }

  Widget _sheetField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(color: Colors.white),
      decoration: _inputDecoration(label),
    );
  }

  Widget _buildShadedWhatsAppButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF25D366), Color(0xFF128C7E)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF5DF29A).withOpacity(0.45),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF128C7E).withOpacity(0.45),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.chat_rounded, color: Colors.white, size: 17),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoldCallButton({required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFE6C55A), Color(0xFFB58E24)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: _gold.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.phone_rounded, color: _bgDark, size: 17),
            SizedBox(width: 6),
            Text(
              'اتصال',
              style: TextStyle(
                color: _bgDark,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim().toLowerCase();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _cardDark,
          foregroundColor: Colors.white,
          title: const Text(
            'إعلانات صلالة المميزة',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.5),
          ),
          actions: [
            TextButton.icon(
              onPressed: () =>
                  _openWhatsApp(_ownerWhatsapp, 'حجز مساحة إعلانية في صلالة'),
              icon: const Icon(Icons.campaign_rounded, color: _gold, size: 19),
              label: const Text(
                'أعلن معنا',
                style: TextStyle(color: _gold, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: _gold,
          foregroundColor: _bgDark,
          onPressed: _showAddAdSheet,
          icon: const Icon(Icons.add_business_rounded),
          label: const Text(
            'إضافة إعلان',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('salalah_ads')
              .where('active', isEqualTo: true)
              .snapshots(),
          builder: (context, snapshot) {
            final liveAds = (snapshot.data?.docs ?? [])
                .map((d) => _AdItem.fromMap(d.data() as Map<String, dynamic>))
                .toList();
            final allAds = liveAds.isNotEmpty ? liveAds : _sampleAds;

            final filtered = allAds.where((ad) {
              final catOk = _selectedCategory == 'all' ||
                  ad.category == _selectedCategory;
              final text =
                  '${ad.title} ${ad.subtitle} ${ad.location}'.toLowerCase();
              final searchOk = query.isEmpty || text.contains(query);
              return catOk && searchOk;
            }).toList();

            final featuredAds = allAds.where((ad) => ad.featured).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن إعلانات، خدمات، عقارات...',
                    hintStyle: const TextStyle(color: Colors.white54),
                    prefixIcon: const Icon(Icons.search, color: _gold),
                    filled: true,
                    fillColor: _cardDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: _gold.withOpacity(0.25)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'إعلانات صلالة المميزة',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _gold.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _gold.withOpacity(0.5)),
                      ),
                      child: const Text(
                        'معتمد - Verified',
                        style: TextStyle(
                          color: _gold,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (featuredAds.isNotEmpty)
                  SizedBox(
                    height: 145,
                    child: PageView.builder(
                      itemCount: featuredAds.length,
                      itemBuilder: (context, i) {
                        final ad = featuredAds[i];
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1F2430), Color(0xFF12151C)],
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: _gold.withOpacity(0.65),
                              width: 1.2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: _gold,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'إعلان مميز (Sponsored)',
                                  style: TextStyle(
                                    color: _bgDark,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Text(
                                ad.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                ad.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 82,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final cat = _categories[i];
                      final isSelected = _selectedCategory == cat.id;
                      return InkWell(
                        onTap: () {
                          setState(() {
                            _selectedCategory = isSelected ? 'all' : cat.id;
                          });
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 88,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? _gold.withOpacity(0.2)
                                : _cardDark,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected ? _gold : Colors.white12,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(cat.icon, color: _gold, size: 22),
                              const SizedBox(height: 6),
                              Text(
                                cat.label,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                ...filtered.map((ad) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _cardDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                ad.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              '👁 ${ad.views}',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          ad.subtitle,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: _gold,
                              size: 15,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              ad.location,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildShadedWhatsAppButton(
                                label: 'واتساب',
                                onTap: () =>
                                    _openWhatsApp(ad.whatsapp, ad.title),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildGoldCallButton(
                                onTap: () => _makeCall(ad.phone),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }
}
