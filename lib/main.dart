import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'dart:async';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    runApp(const SalalahApp());
  } catch (e) {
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

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
  bool _isLoading = false;

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red, duration: const Duration(seconds: 5)),
    );
  }

  Future<void> _saveUserToFirestore(User user) async {
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'email': user.email ?? '',
      'name': user.displayName ?? (user.email?.split('@').first ?? 'مستخدم صلالة'),
      'photoUrl': user.photoURL ?? '',
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  void _login() async {
    if (_emailController.text.trim().isEmpty || _passController.text.trim().isEmpty) {
      return _showError('الرجاء إدخال البريد وكلمة المرور');
    }
    setState(() => _isLoading = true);
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passController.text.trim(),
      );
      if (cred.user != null) await _saveUserToFirestore(cred.user!);
    } catch (e) {
      if (mounted) _showError('خطأ في الدخول: $e');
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
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passController.text.trim(),
      );
      if (cred.user != null) await _saveUserToFirestore(cred.user!);
    } catch (e) {
      if (mounted) _showError('خطأ في إنشاء الحساب: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      await _googleSignIn.signOut();
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final userCred = await FirebaseAuth.instance.signInWithCredential(credential);
      if (userCred.user != null) await _saveUserToFirestore(userCred.user!);
    } catch (e) {
      if (mounted) {
        final errStr = e.toString();
        if (errStr.contains('ApiException: 10')) {
          _showError('تأكد من إضافة بصمة SHA-1 في إعدادات Firebase ثم أعد المحاولة');
        } else {
          _showError('خطأ في الدخول بجوجل: $e');
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("صلالة للمحاسبة والشات", style: GoogleFonts.cairo(fontSize: 26, fontWeight: FontWeight.bold, color: const Color(0xFFD4AF37))),
              const SizedBox(height: 20),
              const Icon(Icons.diamond_outlined, size: 60, color: Color(0xFFD4AF37)),
              const SizedBox(height: 30),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  labelStyle: TextStyle(color: Colors.white70),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFD4AF37))),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _passController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور',
                  labelStyle: TextStyle(color: Colors.white70),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFD4AF37))),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 20),
              _isLoading
                  ? const CircularProgressIndicator(color: Color(0xFFD4AF37))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD4AF37), foregroundColor: Colors.black),
                          onPressed: _login,
                          child: const Text('دخول'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, side: const BorderSide(color: Color(0xFFD4AF37))),
                          onPressed: _register,
                          child: const Text('حساب جديد', style: TextStyle(color: Color(0xFFD4AF37))),
                        ),
                      ],
                    ),
              const SizedBox(height: 20),
              const Text("أو", style: TextStyle(color: Colors.white54)),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                icon: const Icon(Icons.g_mobiledata, size: 32, color: Colors.blue),
                label: const Text('تسجيل الدخول السريع بجوجل', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.white, minimumSize: const Size(double.infinity, 52)),
                onPressed: _isLoading ? null : _signInWithGoogle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tapCount = 0;
  DateTime? _lastTapTime;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email ?? '',
        'name': user.displayName ?? (user.email?.split('@').first ?? 'مستخدم صلالة'),
        'photoUrl': user.photoURL ?? '',
        'isOnline': true,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  void _handleSecretTap() {
    final now = DateTime.now();
    if (_lastTapTime == null || now.difference(_lastTapTime!) > const Duration(seconds: 1)) {
      _tapCount = 1;
    } else {
      _tapCount++;
    }
    _lastTapTime = now;
    if (_tapCount == 5) {
      _tapCount = 0;
      _showLoginDialog();
    }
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
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          user?.displayName ?? user?.email ?? '',
          style: const TextStyle(fontSize: 14, color: Color(0xFFD4AF37)),
        ),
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
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SalalahChatScreen())),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(border: Border.all(color: const Color(0xFF25D366), width: 1.5), borderRadius: BorderRadius.circular(15)),
                      child: const Text('صلالة شات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF25D366))),
                    ),
                  ),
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

  void _showNewChatByEmailDialog() {
    final emailCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('بدء محادثة جديدة', style: TextStyle(color: Color(0xFF075E54), fontWeight: FontWeight.bold)),
        content: TextField(
          controller: emailCtrl,
          keyboardType: TextInputType.emailAddress,
          style: const TextStyle(color: Colors.black),
          decoration: const InputDecoration(hintText: 'أدخل البريد الإلكتروني للمستخدم'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF25D366)),
            onPressed: () async {
              final searchEmail = emailCtrl.text.trim();
              if (searchEmail.isEmpty) return;
              final query = await FirebaseFirestore.instance.collection('users').where('email', isEqualTo: searchEmail).get();
              if (!mounted) return;
              Navigator.pop(ctx);
              if (query.docs.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('هذا البريد غير مسجل في صلالة شات بعد')));
              } else {
                final doc = query.docs.first;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatRoomScreen(
                      receiverEmail: doc['name'] ?? doc['email'],
                      receiverId: doc.id,
                    ),
                  ),
                );
              }
            },
            child: const Text('بدء الدردشة', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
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
            IconButton(icon: const Icon(Icons.public, color: Colors.white), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const NewsScreen()))),
            IconButton(icon: const Icon(Icons.play_circle_fill, color: Colors.white), onPressed: () => setState(() => _isYoutubeOpen = !_isYoutubeOpen)),
            IconButton(icon: const Icon(Icons.facebook, color: Colors.white), onPressed: () => _launchURL('https://www.facebook.com/share/1AMaQVxWKz/')),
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

                  return ListView.separated(
                    itemCount: users.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 70),
                    itemBuilder: (context, index) {
                      final data = users[index].data() as Map<String, dynamic>;
                      final email = data['email'] ?? 'مستخدم غير معروف';
                      final name = (data['name'] != null && data['name'].toString().isNotEmpty) ? data['name'] : email;
                      final photoUrl = data['photoUrl'] ?? '';

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF075E54),
                          backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                          child: photoUrl.isEmpty ? Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white)) : null,
                        ),
                        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                        subtitle: Text(email, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ChatRoomScreen(receiverEmail: name, receiverId: users[index].id))),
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
          onPressed: _showNewChatByEmailDialog,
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
                      style: const TextStyle(color: Colors.black),
                      decoration: const InputDecoration(hintText: 'اكتب رسالة...', hintStyle: TextStyle(color: Colors.grey), border: InputBorder.none, contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 15)),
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

class NewsScreen extends StatelessWidget {
  const NewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 8,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A0C),
        appBar: AppBar(
          backgroundColor: const Color(0xFF075E54),
          title: const Text('أخبار العالم', style: TextStyle(color: Colors.white)),
          bottom: const TabBar(
            isScrollable: true,
            indicatorColor: Color(0xFFD4AF37),
            labelColor: Color(0xFFD4AF37),
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: 'الجزيرة'), Tab(text: 'العربية'), Tab(text: 'BBC عربي'), Tab(text: 'رويترز'),
              Tab(text: 'سكاي نيوز'), Tab(text: 'CNN'), Tab(text: 'BBC'), Tab(text: 'Al Jazeera'),
            ],
          ),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity, padding: const EdgeInsets.all(10), color: Colors.red[900],
              child: const Text('عاجل: متابعة مستمرة لأهم الأحداث والتطورات العالمية...', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            const Expanded(
              child: TabBarView(
                children: [
                  NewsWebView(url: 'https://www.aljazeera.net'), NewsWebView(url: 'https://www.alarabiya.net'),
                  NewsWebView(url: 'https://www.bbc.com/arabic'), NewsWebView(url: 'https://www.reuters.com/ar/'),
                  NewsWebView(url: 'https://www.skynewsarabia.com'), NewsWebView(url: 'https://edition.cnn.com'),
                  NewsWebView(url: 'https://www.bbc.com/news'), NewsWebView(url: 'https://www.aljazeera.com'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NewsWebView extends StatefulWidget {
  final String url;
  const NewsWebView({super.key, required this.url});
  @override
  State<NewsWebView> createState() => _NewsWebViewState();
}

class _NewsWebViewState extends State<NewsWebView> {
  late WebViewController _controller;
  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(widget.url));
  }
  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: _controller);
  }
}
