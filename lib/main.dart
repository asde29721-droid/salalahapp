import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart' as xml;
import 'dart:async';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    runApp(const SalalahApp());
  } catch (e, stack) {
    runApp(MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: Text('خطأ في التشغيل:\n$e', style: const TextStyle(color: Colors.red))),
      ),
    ));
  }
}

class SalalahApp extends StatelessWidget {
  const SalalahApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'صلالة',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar'), Locale('en')],
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0A0C),
        textTheme: GoogleFonts.cairoTextTheme(Theme.of(context).textTheme),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFFD4AF37))));
        }
        if (snapshot.hasData) return const HomeScreen();
        return const LoginScreen();
      },
    );
  }
}

// ==========================================
// 1. شاشة تسجيل الدخول (تصميم فخم ومرتب)
// ==========================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  bool _isLoading = false;

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  void _login() async {
    if (_emailController.text.trim().isEmpty || _passController.text.trim().isEmpty) {
      return _showError('الرجاء إدخال البريد وكلمة المرور');
    }
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passController.text.trim(),
      );
    } catch (e) {
      if (mounted) _showError('خطأ: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _register() async {
    if (_emailController.text.trim().isEmpty || _passController.text.trim().isEmpty) {
      return _showError('الرجاء إدخال البريد وكلمة المرور');
    }
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passController.text.trim(),
      );
    } catch (e) {
      if (mounted) _showError('خطأ: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        if (mounted) _showError('تم إلغاء تسجيل الدخول بحساب جوجل');
        return;
      }
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      if (googleAuth.accessToken == null && googleAuth.idToken == null) {
        if (mounted) _showError('تعذر الحصول على بيانات التحقق من حساب جوجل');
        return;
      }
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
    } catch (e) {
      if (mounted) _showError('خطأ في جوجل: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // جعل الشاشة قابلة للسحب عشان الكيبورد ما يغطي الأزرار
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 30.0, vertical: 40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.diamond_outlined, size: 80, color: Color(0xFFD4AF37)),
              const SizedBox(height: 20),
              Text(
                "صلالة للمحاسبة والشات",
                style: GoogleFonts.cairo(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFFD4AF37)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 50),
              
              // حقول الإدخال
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  labelStyle: TextStyle(color: Colors.white70),
                  prefixIcon: Icon(Icons.email, color: Color(0xFFD4AF37)),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFD4AF37))),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFD4AF37), width: 2)),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _passController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور',
                  labelStyle: TextStyle(color: Colors.white70),
                  prefixIcon: Icon(Icons.lock, color: Color(0xFFD4AF37)),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFD4AF37))),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFD4AF37), width: 2)),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              
              const SizedBox(height: 40),
              
              // أزرار الدخول
              _isLoading 
                ? const CircularProgressIndicator(color: Color(0xFFD4AF37))
                : Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD4AF37),
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _login,
                          child: const Text('دخول', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFD4AF37)),
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _register,
                          child: const Text('حساب جديد', style: TextStyle(fontSize: 16, color: Color(0xFFD4AF37))),
                        ),
                      ),
                    ],
                  ),
              
              const SizedBox(height: 40),
              const Row(
                children: [
                  Expanded(child: Divider(color: Colors.white54)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text("أو", style: TextStyle(color: Colors.white54)),
                  ),
                  Expanded(child: Divider(color: Colors.white54)),
                ],
              ),
              const SizedBox(height: 30),
              
              // زر جوجل
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.g_mobiledata, size: 35, color: Colors.blue),
                  label: const Text('تسجيل الدخول بحساب جوجل', style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _isLoading ? null : _signInWithGoogle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 2. الشاشة الرئيسية
// ==========================================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tapCount = 0;
  DateTime? _lastTapTime;

  void _handleSecretTap() {
    final now = DateTime.now();
    if (_lastTapTime == null || now.difference(_lastTapTime!) > const Duration(seconds: 1)) {
      _tapCount = 1;
    } else {
      _tapCount++;
    }
    _lastTapTime = now;
    if (_tapCount == 5) { _tapCount = 0; _showLoginDialog(); }
  }

  void _showLoginDialog() {
    final TextEditingController userController = TextEditingController();
    final TextEditingController passController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF141418),
        shape: RoundedRectangleBorder(side: const BorderSide(color: Color(0xFFD4AF37), width: 1.5), borderRadius: BorderRadius.circular(20)),
        title: const Text('دخول المطورين', style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: userController, decoration: const InputDecoration(labelText: 'اسم المستخدم', labelStyle: TextStyle(color: Colors.white70))),
            TextField(controller: passController, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'كلمة المرور', labelStyle: TextStyle(color: Colors.white70))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء', style: TextStyle(color: Colors.redAccent))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD4AF37), foregroundColor: Colors.black),
            onPressed: () {
              if (userController.text == 'admin' && passController.text == '7777777777') {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الدخول للوحة التحكم بنجاح!'), backgroundColor: Colors.green));
              }
            },
            child: const Text('دخول'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white54),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              await GoogleSignIn().signOut();
            },
          )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("صلالة للمحاسبة والشات", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37))),
                    SizedBox(height: 20),
                    Icon(Icons.diamond_outlined, size: 80, color: Color(0xFFD4AF37)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 50),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  // صلالة شات على اليمين
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SalalahChatScreen())),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(border: Border.all(color: const Color(0xFF25D366), width: 1.5), borderRadius: BorderRadius.circular(15)),
                      child: const Text('صلالة شات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF25D366))),
                    ),
                  ),
                  // صلالة للمحاسبة على الشمال
                  GestureDetector(
                    onTap: _handleSecretTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(border: Border.all(color: const Color(0xFFD4AF37), width: 1.5), borderRadius: BorderRadius.circular(15)),
                      child: const Text('صلالة للمحاسبة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37))),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
  late WebViewController _youtubeController;

  @override
  void initState() {
    super.initState();
    _youtubeController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse('https://m.youtube.com'));
  }

  void _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لا يمكن فتح الرابط')));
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
          title: const Text('صلالة شات', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          actions: [
            // 1. زر التحديث على اليسار (مكان الفيسبوك سابقاً)
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white), 
              tooltip: 'تحديث',
              onPressed: () {
                if (_isYoutubeOpen) {
                  _youtubeController.reload();
                } else {
                  // لو كان في الصفحة الرئيسية، ممكن نضيف تحديث للشات لاحقاً
                }
              }
            ),
            // 2. زر الأخبار
            IconButton(
              icon: const Icon(Icons.public, color: Colors.white), 
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const NewsScreen()))
            ),
            // 3. زر اليوتيوب
            IconButton(
              icon: const Icon(Icons.play_circle_fill, color: Colors.white), 
              onPressed: () => setState(() => _isYoutubeOpen = !_isYoutubeOpen)
            ),
            // 4. زر الفيسبوك على اليمين (مكان التحديث سابقاً)
            IconButton(
              icon: const Icon(Icons.facebook, color: Colors.white), 
              onPressed: () => _launchURL('https://www.facebook.com/share/1AMaQVxWKz/')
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
              ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('users').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text('لا يوجد مستخدمون آخرون حالياً', style: TextStyle(color: Colors.grey)));
                  }
                  final users = snapshot.data!.docs.where((doc) => doc.id != currentUser?.uid).toList();
                  if (users.isEmpty) return const Center(child: Text('أنت المستخدم الوحيد المسجل حالياً', style: TextStyle(color: Colors.grey)));

                  return ListView.builder(
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final user = users[index];
                      final email = user['email'] ?? 'مستخدم غير معروف';
                      return ListTile(
                        leading: CircleAvatar(backgroundColor: const Color(0xFF075E54), child: Text(email[0].toUpperCase(), style: const TextStyle(color: Colors.white))),
                        title: Text(email, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                        subtitle: const Text('اضغط لبدء المحادثة', style: TextStyle(color: Colors.grey)),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ChatRoomScreen(receiverEmail: email, receiverId: user.id))),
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

// ==========================================
// 4. شاشة غرفة الدردشة
// ==========================================
class ChatRoomScreen extends StatefulWidget {
  final String receiverEmail;
  final String receiverId;
  const ChatRoomScreen({super.key, required this.receiverEmail, required this.receiverId});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _msgController = TextEditingController();
  final _currentUser = FirebaseAuth.instance.currentUser;

  void _sendMessage() async {
    if (_msgController.text.trim().isEmpty) return;
    final msg = _msgController.text.trim();
    _msgController.clear();
    await FirebaseFirestore.instance.collection('messages').add({
      'senderId': _currentUser!.uid,
      'senderEmail': _currentUser!.email,
      'receiverId': widget.receiverId,
      'message': msg,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECE5DD),
      appBar: AppBar(
        backgroundColor: const Color(0xFF075E54),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.receiverEmail, style: const TextStyle(fontSize: 16, color: Colors.white)),
            const Text('متصل الآن', style: TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.call, color: Colors.white), onPressed: () {}),
          IconButton(icon: const Icon(Icons.videocam, color: Colors.white), onPressed: () {}),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('messages')
                  .where('senderId', whereIn: [_currentUser!.uid, widget.receiverId])
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final messages = snapshot.data!.docs.where((doc) => 
                  (doc['senderId'] == _currentUser!.uid && doc['receiverId'] == widget.receiverId) ||
                  (doc['senderId'] == widget.receiverId && doc['receiverId'] == _currentUser!.uid)
                ).toList();

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(10),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMe = msg['senderId'] == _currentUser!.uid;
                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(color: isMe ? const Color(0xFFDCF8C6) : Colors.white, borderRadius: BorderRadius.circular(15)),
                        child: Text(msg['message'], style: const TextStyle(color: Colors.black, fontSize: 16)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            color: Colors.transparent,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(25)),
                    child: TextField(
                      controller: _msgController,
                      decoration: const InputDecoration(hintText: 'اكتب رسالة...', border: InputBorder.none, contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 15)),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: const Color(0xFF25D366),
                  child: IconButton(icon: const Icon(Icons.send, color: Colors.white), onPressed: _sendMessage),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 5. شاشة الأخبار (12 قناة + شريط عاجل تلقائي)
// ==========================================
class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  final List> _channels = [
    {'name': 'الجزيرة', 'url': 'https://www.aljazeera.net/aljazeerarss/a7c186be-1baa-4bd4-9d80-a84db769f779/73d0e1b4-532f-45ef-b135-bfdff8b8cab9'},
    {'name': 'العربية', 'url': 'https://www.alarabiya.net/.mrss/ar.xml'},
    {'name': 'BBC عربي', 'url': 'https://feeds.bbci.co.uk/arabic/rss.xml'},
    {'name': 'سكاي نيوز', 'url': 'https://www.skynewsarabia.com/rss.xml'},
    {'name': 'رويترز عربي', 'url': 'https://www.reuters.com/ar/rss'},
    {'name': 'فرانس 24 عربي', 'url': 'https://www.france24.com/ar/rss'},
    {'name': 'Al Jazeera', 'url': 'https://www.aljazeera.com/xml/rss/all.xml'},
    {'name': 'BBC News', 'url': 'https://feeds.bbci.co.uk/news/rss.xml'},
    {'name': 'CNN', 'url': 'http://rss.cnn.com/rss/edition.rss'},
    {'name': 'Reuters', 'url': 'https://news.google.com/rss/search?q=when:24h+site:reuters.com&ceid=US:en&hl=en-US&gl=US'},
    {'name': 'Sky News', 'url': 'https://feeds.skynews.com/feeds/rss/world.xml'},
    {'name': 'France 24', 'url': 'https://www.france24.com/en/rss'},
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _channels.length,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A0C),
        appBar: AppBar(
          backgroundColor: const Color(0xFF075E54),
          title: const Text('غرفة الأخبار العالمية', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          bottom: TabBar(
            isScrollable: true,
            indicatorColor: const Color(0xFFD4AF37),
            labelColor: const Color(0xFFD4AF37),
            unselectedLabelColor: Colors.white70,
            tabs: _channels.map((c) => Tab(text: c['name'])).toList(),
          ),
        ),
        body: Column(
          children: [
            // شريط الأخبار العاجلة (تلقائي)
            const NewsTicker(),
            Expanded(
              child: TabBarView(
                children: _channels.map((c) => NewsListView(feedUrl: c['url']!)).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// شريط الأخبار التلقائي
class NewsTicker extends StatefulWidget {
  const NewsTicker({super.key});
  @override
  State<NewsTicker> createState() => _NewsTickerState();
}

class _NewsTickerState extends State<NewsTicker> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  Timer? _timer;
  List<String> _headlines = ['جاري تحميل الأخبار العاجلة...'];

  @override
  void initState() {
    super.initState();
    _fetchHeadlines();
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_currentPage < _headlines.length - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  Future<void> _fetchHeadlines() async {
    try {
      final response = await http.get(Uri.parse('https://www.aljazeera.net/aljazeerarss/a7c186be-1baa-4bd4-9d80-a84db769f779/73d0e1b4-532f-45ef-b135-bfdff8b8cab9'));
      if (response.statusCode == 200) {
        final document = xml.XmlDocument.parse(response.body);
        final items = document.findAllElements('item').take(10);
        setState(() {
          _headlines = items.map((node) => node.findElements('title').first.text).toList();
        });
      }
    } catch (e) {
      setState(() {
        _headlines = ['تعذر جلب الأخبار العاجلة حالياً.'];
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      width: double.infinity,
      color: Colors.red[900],
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Text('عاجل:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _headlines.length,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                return Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    _headlines[index],
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// قائمة الأخبار لكل قناة (تصميم بطاقات)
class NewsListView extends StatefulWidget {
  final String feedUrl;
  const NewsListView({super.key, required this.feedUrl});
  @override
  State<NewsListView> createState() => _NewsListViewState();
}

class _NewsListViewState extends State<NewsListView> {
  late Future<List>> _newsFuture;

  @override
  void initState() {
    super.initState();
    _newsFuture = _fetchNews();
  }

  Future<List>> _fetchNews() async {
    final List<String> candidateUrls = [widget.feedUrl];
    if (widget.feedUrl.contains('alarabiya.net')) {
      candidateUrls.addAll([
        'https://www.alarabiya.net/.mrss/ar/arab-and-world.xml',
        'https://www.alarabiya.net/.mrss/ar/middle-east.xml',
      ]);
    } else if (widget.feedUrl.contains('skynewsarabia.com')) {
      candidateUrls.addAll([
        'https://www.skynewsarabia.com/rss.xml',
        'https://www.skynewsarabia.com/web/rss/1/rss.xml',
      ]);
    } else if (widget.feedUrl.contains('reuters.com')) {
      candidateUrls.add(
        'https://news.google.com/rss/search?q=site:reuters.com&hl=en-US&gl=US&ceid=US:en',
      );
    }

    for (final url in candidateUrls) {
      try {
        final response = await http.get(
          Uri.parse(url),
          headers: {
            'User-Agent': 'Mozilla/5.0 (Mobile; Flutter RSS Reader)',
            'Accept': 'application/rss+xml, application/xml, text/xml, */*',
          },
        ).timeout(const Duration(seconds: 12));

        if (response.statusCode == 200 && response.body.trim().isNotEmpty) {
          final document = xml.XmlDocument.parse(response.body);
          final items = document.findAllElements('item');
          final parsed = >[];

          for (final node in items) {
            final titleNodes = node.findElements('title');
            final linkNodes = node.findElements('link');
            final dateNodes = node.findElements('pubDate');

            final title = titleNodes.isNotEmpty ? titleNodes.first.innerText.trim() : '';
            String link = linkNodes.isNotEmpty ? linkNodes.first.innerText.trim() : '';
            if (link.isEmpty && linkNodes.isNotEmpty) {
              link = linkNodes.first.getAttribute('href')?.trim() ?? '';
            }
            final date = dateNodes.isNotEmpty ? dateNodes.first.innerText.trim() : '';

            if (title.isNotEmpty && link.isNotEmpty) {
              parsed.add({
                'title': title,
                'link': link,
                'date': date,
              });
            }
          }

          if (parsed.isNotEmpty) {
            return parsed;
          }
        }
      } catch (_) {
        continue;
      }
    }
    return [];
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List>>(
      future: _newsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFFD4AF37)));
        }
        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('لا توجد أخبار متاحة حالياً', style: TextStyle(color: Colors.white54)));
        }
        
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final newsItem = snapshot.data![index];
            return Card(
              color: const Color(0xFF141418),
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
                side: const BorderSide(color: Color(0x33D4AF37), width: 1),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                title: Text(
                  newsItem['title']!,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(newsItem['date']!, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ),
                trailing: const Icon(Icons.arrow_forward_ios, color: Color(0xFFD4AF37), size: 16),
                onTap: () async {
                  final Uri uri = Uri.parse(newsItem['link']!);
                  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لا يمكن فتح الخبر')));
                    }
                  }
                },
              ),
            );
          },
        );
      },
    );
  }
}
