import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/ad_model.dart';
import '../../widgets/ads/ad_card_widget.dart';
import '../../widgets/ads/add_ad_sheet.dart';

class SalalahAdsScreen extends StatefulWidget {
  const SalalahAdsScreen({super.key});

  @override
  State<SalalahAdsScreen> createState() => _SalalahAdsScreenState();
}

class _SalalahAdsScreenState extends State<SalalahAdsScreen> {
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141820);
  static const Color _gold = Color(0xFFD4AF37);

  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedCategory = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openWhatsApp(String phoneDigits, String adTitle) async {
    final clean = phoneDigits.replaceAll(RegExp(r'[^0-9]'), '');
    final target = clean.isEmpty ? SalalahAdsCatalog.ownerWhatsapp : clean;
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
              onPressed: () => _openWhatsApp(
                SalalahAdsCatalog.ownerWhatsapp,
                'حجز مساحة إعلانية في صلالة',
              ),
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
          onPressed: () => AddAdSheet.show(context),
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
                .map((d) => AdItem.fromMap(d.data() as Map<String, dynamic>))
                .toList();
            final allAds =
                liveAds.isNotEmpty ? liveAds : SalalahAdsCatalog.sampleAds;

            final filtered = allAds.where((ad) {
              final catOk = _selectedCategory == 'all' ||
                  ad.category == _selectedCategory;
              final text =
                  '${ad.title} ${ad.subtitle} ${ad.location}'.toLowerCase();
              return catOk && (query.isEmpty || text.contains(query));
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
                if (featuredAds.isNotEmpty) _buildFeaturedSlider(featuredAds),
                const SizedBox(height: 16),
                _buildCategoriesRow(),
                const SizedBox(height: 16),
                ...filtered.map(
                  (ad) => AdCardWidget(
                    ad: ad,
                    onWhatsAppTap: () => _openWhatsApp(ad.whatsapp, ad.title),
                    onCallTap: () => _makeCall(ad.phone),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFeaturedSlider(List<AdItem> featuredAds) {
    return SizedBox(
      height: 140,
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
              border: Border.all(color: _gold.withOpacity(0.65), width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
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
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategoriesRow() {
    return SizedBox(
      height: 82,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: SalalahAdsCatalog.categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final cat = SalalahAdsCatalog.categories[i];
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
                color: isSelected ? _gold.withOpacity(0.2) : _cardDark,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: isSelected ? _gold : Colors.white12),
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
                    style: const TextStyle(color: Colors.white, fontSize: 10.5),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
