import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../news/news_screen.dart';
import 'chat_room_screen.dart';

// ==========================================
// 3. شاشة صلالة شات
// ==========================================
class SalalahChatScreen extends StatefulWidget {
  const SalalahChatScreen({super.key});
  @override
  State<SalalahChatScreen> createState() => _SalalahChatScreenState();
}

class _SalalahChatScreenState extends State<SalalahChatScreen> {
  bool _isYoutubeOpen = false;
  late final WebViewController _youtubeController;

  @override
  void initState() {
    super.initState();
    _youtubeController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse('https://m.youtube.com'));
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لا يمكن فتح الرابط')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFECE5DD),
        appBar: AppBar(
          backgroundColor: const Color(0xFF075E54),
          title: const Text(
            'صلالة شات',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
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
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NewsScreen()),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.play_circle_fill, color: Colors.white),
              onPressed: () => setState(() => _isYoutubeOpen = !_isYoutubeOpen),
            ),
            IconButton(
              icon: const Icon(Icons.facebook, color: Colors.white),
              onPressed: () =>
                  _launchURL('https://www.facebook.com/share/1AMaQVxWKz/'),
            ),
          ],
        ),
        body: Column(
          children: [
            if (_isYoutubeOpen)
              Container(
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
                            onPressed: () =>
                                setState(() => _isYoutubeOpen = false),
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
              ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .snapshots(),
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
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا يوجد مستخدمون آخرون حالياً',
                        style: TextStyle(color: Colors.grey),
                      ),
                    );
                  }
                  final users = snapshot.data!.docs
                      .where((doc) => doc.id != currentUser?.uid)
                      .toList();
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
                      final user = users[index];
                      final data = user.data() as Map<String, dynamic>?;
                      final email =
                          (data?['email'] as String?) ?? 'مستخدم غير معروف';
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF075E54),
                          child: Text(
                            email.isNotEmpty ? email[0].toUpperCase() : '?',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(
                          email,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        subtitle: const Text(
                          'اضغط لبدء المحادثة',
                          style: TextStyle(color: Colors.grey),
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ChatRoomScreen(
                              receiverEmail: email,
                              receiverId: user.id,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF25D366),
          onPressed: () {},
          child: const Icon(Icons.chat, color: Colors.white),
        ),
        bottomNavigationBar: BottomNavigationBar(
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF075E54),
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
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
}
