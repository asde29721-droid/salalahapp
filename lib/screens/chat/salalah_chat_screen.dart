import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../ads/salalah_ads_screen.dart';
import '../news/news_screen.dart';
import 'chat_room_screen.dart';

class SalalahChatScreen extends StatefulWidget {
  final String? currentUserId;
  final String? currentUserName;

  const SalalahChatScreen({
    super.key,
    this.currentUserId,
    this.currentUserName,
  });

  @override
  State<SalalahChatScreen> createState() => _SalalahChatScreenState();
}

class _SalalahChatScreenState extends State<SalalahChatScreen> {
  static const Color _bgDark = Color(0xFF0B141A);
  static const Color _surfaceDark = Color(0xFF141F26);
  static const Color _waGreenBright = Color(0xFF25D366);
  static const Color _waGreenDeep = Color(0xFF075E54);
  static const Color _gold = Color(0xFFD4AF37);
  static const String _facebookUrl =
      'https://www.facebook.com/share/1AMaQVxWKz/';
  static const String _youtubeMobileUrl = 'https://m.youtube.com';
  static const String _developerWhatsappUrl =
      'https://wa.me/601169121455?text=%D9%85%D8%B1%D8%AD%D8%A8%D8%A7%D9%8B%20%D8%A3%D8%A8%D9%88%20%D8%B3%D8%A7%D9%84%D9%85%D8%8C%20%D8%A3%D8%AA%D9%88%D8%A7%D8%B5%D9%84%20%D9%85%D8%B9%D9%83%20%D8%B9%D8%A8%D8%B1%20%D8%B5%D9%84%D8%A7%D9%84%D8%A9%20%D8%B4%D8%A7%D8%AA';

  bool _isYoutubeOpen = false;
  int _selectedNavIndex = 0;
  int _selectedFilter = 0;
  final TextEditingController _searchCtrl = TextEditingController();
  late final WebViewController _youtubeController;

  String get _resolvedCurrentUserId {
    final passedId = widget.currentUserId?.trim() ?? '';
    if (passedId.isNotEmpty) return passedId;
    return FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
  }

  String get _resolvedCurrentUserName {
    final passedName = widget.currentUserName?.trim() ?? '';
    if (passedName.isNotEmpty) return passedName;
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName?.trim() ?? '';
    if (displayName.isNotEmpty) return displayName;
    final email = user?.email?.trim() ?? '';
    if (email.isNotEmpty && email.contains('@')) return email.split('@').first;
    return 'مستخدم صلالة';
  }

  @override
  void initState() {
    super.initState();
    _youtubeController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(_youtubeMobileUrl));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _launchExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا يمكن فتح الرابط حالياً')),
      );
    }
  }

  void _openChatWithUser({
    required String receiverId,
    required String receiverEmail,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(
          receiverEmail: receiverEmail,
          receiverId: receiverId,
        ),
      ),
    );
  }

  void _onNavItemTapped(int index) {
    setState(() => _selectedNavIndex = index);
    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SalalahAdsScreen()),
      );
    } else if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const NewsScreen()),
      );
    } else if (index == 3) {
      _launchExternalUrl(_developerWhatsappUrl);
    }
  }

  Widget _buildShadedActionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    List<Color> colors = const [_waGreenBright, _waGreenDeep],
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: Colors.white.withOpacity(0.22),
                width: 0.9,
              ),
              boxShadow: [
                BoxShadow(
                  color: colors.last.withOpacity(0.45),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 19),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeUserId = _resolvedCurrentUserId;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _surfaceDark,
          elevation: 4,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'صلالة شات',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              Text(
                _resolvedCurrentUserName,
                style: const TextStyle(color: _gold, fontSize: 11.5),
              ),
            ],
          ),
          actions: [
            _buildShadedActionButton(
              icon: Icons.public,
              tooltip: 'الأخبار العالمية (14 قناة)',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NewsScreen()),
              ),
            ),
            _buildShadedActionButton(
              icon: Icons.play_circle_fill,
              tooltip: 'يوتيوب',
              colors: const [Color(0xFFE53935), Color(0xFF8E0000)],
              onTap: () => setState(() => _isYoutubeOpen = !_isYoutubeOpen),
            ),
            _buildShadedActionButton(
              icon: Icons.facebook,
              tooltip: 'فيسبوك',
              colors: const [Color(0xFF1877F2), Color(0xFF0D47A1)],
              onTap: () => _launchExternalUrl(_facebookUrl),
            ),
            _buildShadedActionButton(
              icon: Icons.support_agent_rounded,
              tooltip: 'تواصل مع المطور (+60 11-6912 1455)',
              onTap: () => _launchExternalUrl(_developerWhatsappUrl),
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: Column(
          children: [
            if (_isYoutubeOpen) _buildYoutubePanel(),
            _buildSearchAndFilters(),
            Expanded(child: _buildUsersList(activeUserId)),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        floatingActionButton: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_waGreenBright, _waGreenDeep],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF69F0AE).withOpacity(0.5),
            ),
            boxShadow: [
              BoxShadow(
                color: _waGreenBright.withOpacity(0.35),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: FloatingActionButton(
            backgroundColor: Colors.transparent,
            elevation: 0,
            tooltip: 'تحديث قائمة المحادثات',
            onPressed: () => setState(() {}),
            child: const Icon(Icons.chat_rounded, color: Colors.white),
          ),
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedNavIndex,
          backgroundColor: _surfaceDark,
          selectedItemColor: _waGreenBright,
          unselectedItemColor: Colors.white60,
          type: BottomNavigationBarType.fixed,
          onTap: _onNavItemTapped,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_rounded),
              label: 'المحادثات',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.campaign_rounded),
              label: 'إعلانات صلالة',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.newspaper_rounded),
              label: 'الأخبار',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.support_agent_rounded),
              label: 'المطور',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    const filters = ['الكل', 'المحادثات النشطة', 'الأعمال', 'إعلانات صلالة'];
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      color: _bgDark,
      child: Column(
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'ابحث في المحادثات أو جهات الاتصال...',
              hintStyle: const TextStyle(color: Colors.white54, fontSize: 13.5),
              prefixIcon: const Icon(Icons.search, color: _waGreenBright),
              filled: true,
              fillColor: _surfaceDark,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final active = _selectedFilter == i;
                return InkWell(
                  onTap: () {
                    if (i == 3) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SalalahAdsScreen(),
                        ),
                      );
                      return;
                    }
                    setState(() => _selectedFilter = i);
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: active
                          ? const LinearGradient(
                              colors: [_waGreenBright, _waGreenDeep],
                            )
                          : null,
                      color: active ? null : _surfaceDark,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: active
                            ? const Color(0xFF69F0AE).withOpacity(0.55)
                            : Colors.white12,
                      ),
                    ),
                    child: Text(
                      filters[i],
                      style: TextStyle(
                        color: active ? Colors.white : Colors.white70,
                        fontSize: 12.5,
                        fontWeight:
                            active ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYoutubePanel() {
    return Container(
      height: 270,
      color: Colors.black,
      child: Column(
        children: [
          Container(
            height: 38,
            color: Colors.black,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                  onPressed: () => setState(() => _isYoutubeOpen = false),
                ),
                IconButton(
                  icon:
                      const Icon(Icons.refresh, color: Colors.white, size: 20),
                  onPressed: () => _youtubeController.reload(),
                ),
              ],
            ),
          ),
          Expanded(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: WebViewWidget(controller: _youtubeController),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsersList(String activeUserId) {
    final q = _searchCtrl.text.trim().toLowerCase();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: _waGreenBright),
          );
        }
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'تعذر تحميل قائمة المستخدمين حالياً',
              style: TextStyle(color: Colors.white60),
            ),
          );
        }
        final docs = snapshot.data?.docs ?? const [];
        final users = docs.where((doc) {
          if (doc.id == activeUserId) return false;
          final data = doc.data() as Map<String, dynamic>?;
          final name = (data?['name'] as String?)?.toLowerCase() ?? '';
          final email = (data?['email'] as String?)?.toLowerCase() ?? '';
          return q.isEmpty || name.contains(q) || email.contains(q);
        }).toList();

        if (users.isEmpty) {
          return const Center(
            child: Text(
              'لا توجد محادثات مطابقة حالياً',
              style: TextStyle(color: Colors.white54),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 6),
          itemCount: users.length,
          separatorBuilder: (_, __) => const Divider(
            color: Colors.white10,
            height: 1,
            indent: 72,
          ),
          itemBuilder: (context, index) {
            final userDoc = users[index];
            final data = userDoc.data() as Map<String, dynamic>?;
            final name = (data?['name'] as String?)?.trim() ?? '';
            final email = (data?['email'] as String?)?.trim() ?? '';
            final displayTitle = name.isNotEmpty
                ? name
                : (email.isNotEmpty ? email : 'مستخدم صلالة');
            final initial =
                displayTitle.isNotEmpty ? displayTitle[0].toUpperCase() : '?';

            return ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [_waGreenBright, _waGreenDeep],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _waGreenDeep.withOpacity(0.45),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              title: Text(
                displayTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 15,
                ),
              ),
              subtitle: Row(
                children: [
                  const Icon(
                    Icons.done_all_rounded,
                    color: Color(0xFF53BDEB),
                    size: 16,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      email.isNotEmpty ? email : 'اضغط لبدء المحادثة الآمنة',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
              trailing: const Icon(
                Icons.chevron_left_rounded,
                color: Colors.white38,
              ),
              onTap: () => _openChatWithUser(
                receiverId: userDoc.id,
                receiverEmail: displayTitle,
              ),
            );
          },
        );
      },
    );
  }
}
