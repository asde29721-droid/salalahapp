import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../news/news_screen.dart';
import 'chat_room_screen.dart';

// ==========================================
// 3. شاشة صلالة شات (منفصلة معمارياً عن المحاسبة)
// ==========================================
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
  static const Color _primaryTeal = Color(0xFF075E54);
  static const Color _chatBackground = Color(0xFFECE5DD);
  static const Color _fabGreen = Color(0xFF25D366);
  static const String _facebookUrl = 'https://www.facebook.com/share/1AMaQVxWKz/';
  static const String _youtubeMobileUrl = 'https://m.youtube.com';

  bool _isYoutubeOpen = false;
  int _selectedNavIndex = 0;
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
    if (email.isNotEmpty && email.contains('@')) {
      return email.split('@').first;
    }
    return 'مستخدم صلالة';
  }

  @override
  void initState() {
    super.initState();
    _youtubeController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(_youtubeMobileUrl));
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
        MaterialPageRoute(builder: (_) => const NewsScreen()),
      );
    } else if (index != 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('هذا القسم قيد التجهيز ضمن تحديثات صلالة شات'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeUserId = _resolvedCurrentUserId;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _chatBackground,
        appBar: AppBar(
          backgroundColor: _primaryTeal,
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
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              tooltip: 'تحديث',
              onPressed: () {
                if (_isYoutubeOpen) {
                  _youtubeController.reload();
                } else {
                  setState(() {});
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.public, color: Colors.white),
              tooltip: 'الأخبار',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NewsScreen()),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.play_circle_fill, color: Colors.white),
              tooltip: 'يوتيوب',
              onPressed: () => setState(() => _isYoutubeOpen = !_isYoutubeOpen),
            ),
            IconButton(
              icon: const Icon(Icons.facebook, color: Colors.white),
              tooltip: 'فيسبوك',
              onPressed: () => _launchExternalUrl(_facebookUrl),
            ),
          ],
        ),
        body: Column(
          children: [
            if (_isYoutubeOpen) _buildYoutubePanel(),
            Expanded(
              child: _buildUsersList(activeUserId),
            ),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        floatingActionButton: FloatingActionButton(
          backgroundColor: _fabGreen,
          tooltip: 'تحديث قائمة الدردشة',
          onPressed: () => setState(() {}),
          child: const Icon(Icons.chat, color: Colors.white),
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedNavIndex,
          backgroundColor: Colors.white,
          selectedItemColor: _primaryTeal,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          onTap: _onNavItemTapped,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'المحادثات'),
            BottomNavigationBarItem(icon: Icon(Icons.update), label: 'التحديثات'),
            BottomNavigationBarItem(icon: Icon(Icons.groups), label: 'المجتمعات'),
            BottomNavigationBarItem(icon: Icon(Icons.call), label: 'المكالمات'),
          ],
        ),
      ),
    );
  }

  Widget _buildYoutubePanel() {
    return Container(
      height: 280,
      color: Colors.black,
      child: Column(
        children: [
          Container(
            height: 40,
            color: Colors.black,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => setState(() => _isYoutubeOpen = false),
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
    return StreamBuilder<QuerySnapshot>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'تعذر تحميل قائمة المستخدمين حالياً',
              style: TextStyle(color: Colors.black54),
            ),
          );
        }
        final docs = snapshot.data?.docs ?? const [];
        if (docs.isEmpty) {
          return const Center(
            child: Text(
              'لا يوجد مستخدمون آخرون حالياً',
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        final users = docs.where((doc) => doc.id != activeUserId).toList();
        if (users.isEmpty) {
          return const Center(
            child: Text(
              'أنت المستخدم الوحيد المسجل حالياً',
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, index) {
            final userDoc = users[index];
            final data = userDoc.data();
            final email = (data['email'] as String?)?.trim() ?? '';
            final displayTitle =
                email.isNotEmpty ? email : 'مستخدم غير معروف';
            final initial =
                displayTitle.isNotEmpty ? displayTitle[0].toUpperCase() : '?';

            return ListTile(
              leading: CircleAvatar(
                backgroundColor: _primaryTeal,
                child: Text(
                  initial,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              title: Text(
                displayTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              subtitle: const Text(
                'اضغط لبدء المحادثة',
                style: TextStyle(color: Colors.grey),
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
