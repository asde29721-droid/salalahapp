import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'dart:async';

void main() {
  runApp(const SalalahApp());
}

class SalalahApp extends StatelessWidget {
  const SalalahApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'صلالة',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0A0C),
        textTheme: GoogleFonts.cairoTextTheme(Theme.of(context).textTheme),
      ),
      home: const SplashScreen(),
    );
  }
}

// ==========================================
// 1. شاشة البداية (Splash Screen)
// ==========================================
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CurvedText(
              text: "صلالة للمحاسبة والشات",
              textStyle: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFFD4AF37),
              ),
            ),
            const SizedBox(height: 20),
            const Icon(Icons.diamond_outlined, size: 60, color: Color(0xFFD4AF37)),
          ],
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
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF141418),
          shape: RoundedRectangleBorder(
            side: const BorderSide(color: Color(0xFFD4AF37), width: 1.5),
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('دخول المطورين', style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: userController,
                decoration: const InputDecoration(
                  labelText: 'اسم المستخدم',
                  labelStyle: TextStyle(color: Colors.white70),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFD4AF37))),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: passController,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور',
                  labelStyle: TextStyle(color: Colors.white70),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFD4AF37))),
                ),
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء', style: TextStyle(color: Colors.redAccent)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD4AF37),
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                if (userController.text == 'admin' && passController.text == '7777777777') {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم الدخول للوحة التحكم بنجاح!'), backgroundColor: Colors.green),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('اسم المستخدم أو كلمة المرور غير صحيحة'), backgroundColor: Colors.red),
                  );
                }
              },
              child: const Text('دخول'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CurvedText(
                      text: "صلالة للمحاسبة والشات",
                      textStyle: TextStyle(
                        fontSize: 35,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFD4AF37),
                      ),
                    ),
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
                  // زر صلالة للمحاسبة (نص ذهبي)
                  GestureDetector(
                    onTap: _handleSecretTap,
                    child: Text(
                      'صلالة للمحاسبة',
                      style: GoogleFonts.cairo(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFD4AF37),
                      ),
                    ),
                  ),
                  // زر صلالة شات (نص أخضر)
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const SalalahChatScreen()),
                      );
                    },
                    child: Text(
                      'صلالة شات',
                      style: GoogleFonts.cairo(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF25D366),
                      ),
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
// 3. شاشة صلالة شات (واتساب + اليوتيوب + الأخبار)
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('لا يمكن فتح الرابط: $url')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFECE5DD), 
        appBar: AppBar(
          backgroundColor: const Color(0xFF075E54), 
          title: const Text('صلالة شات', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          actions: [
            IconButton(
              icon: const Icon(Icons.public, color: Colors.white),
              tooltip: 'أخبار الجزيرة',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const NewsScreen()),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.play_circle_fill, color: Colors.white),
              tooltip: 'يوتيوب',
              onPressed: () {
                setState(() {
                  _isYoutubeOpen = !_isYoutubeOpen;
                });
              },
            ),
            IconButton(
              icon: const Icon(Icons.facebook, color: Colors.white),
              tooltip: 'فيسبوك',
              onPressed: () => _launchURL('https://www.facebook.com/share/1AMaQVxWKz/'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Column(
          children: [
            // اليوتيوب المنقسم
            if (_isYoutubeOpen)
              Container(
                height: 300,
                color: Colors.black,
                child: Stack(
                  children: [
                    WebViewWidget(controller: _youtubeController),
                    Positioned(
                      top: 5,
                      left: 5,
                      child: CircleAvatar(
                        backgroundColor: Colors.black54,
                        child: IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () {
                            setState(() {
                              _isYoutubeOpen = false;
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // قائمة المحادثات
            Expanded(
              child: ListView(
                children: [
                  _buildChatTile('مجموعة شباب الغيل', 'الريبي، عادل، عبدالعزيز...', '4:46 م', 'https://i.pravatar.cc/150?img=11'),
                  _buildChatTile('فوري استراحه', 'مع عوضي نقد 3500', '4:28 م', 'https://i.pravatar.cc/150?img=12'),
                  _buildChatTile('مغسلة الرحمة (1)', 'جنازة في غيل باوزير...', '4:27 م', 'https://i.pravatar.cc/150?img=13'),
                  _buildChatTile('دردشة موظفي فروع صلالة', 'فوري: نبقي ماء علاقي', '4:15 م', 'https://i.pravatar.cc/150?img=14'),
                  _buildChatTile('ابو سالم موبايل 2', 'تم', '3:30 م', 'https://i.pravatar.cc/150?img=15'),
                ],
              ),
            ),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.startFloat, // الزر على اليسار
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

  Widget _buildChatTile(String name, String message, String time, String avatarUrl) {
    return ListTile(
      leading: CircleAvatar(backgroundImage: NetworkImage(avatarUrl), radius: 25),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
      subtitle: Text(message, style: TextStyle(color: Colors.grey[600])),
      trailing: Text(time, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      onTap: () {},
    );
  }
}

// ==========================================
// 4. شاشة الأخبار
// ==========================================
class NewsScreen extends StatelessWidget {
  const NewsScreen({super.key});

  void _launchURL(BuildContext context, String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('لا يمكن فتح الرابط: $url')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // قائمة أخبار تجريبية (سيتم ربطها بـ RSS لاحقاً)
    final newsList = [
      {'title': 'عاجل: تطورات جديدة في المشهد السياسي', 'link': 'https://www.aljazeera.net'},
      {'title': 'الاقتصاد العالمي يشهد تحولات كبرى', 'link': 'https://www.aljazeera.net'},
      {'title': 'أخبار الرياضة: نتائج المباريات اليوم', 'link': 'https://www.aljazeera.net'},
      {'title': 'تقنية: إطلاق أحدث الهواتف الذكية', 'link': 'https://www.aljazeera.net'},
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF075E54),
        title: const Text('أخبار الجزيرة', style: TextStyle(color: Colors.white)),
      ),
      body: ListView.builder(
        itemCount: newsList.length,
        itemBuilder: (context, index) {
          return ListTile(
            leading: const Icon(Icons.article, color: Color(0xFFD4AF37)),
            title: Text(newsList[index]['title']!, style: const TextStyle(color: Colors.white)),
            onTap: () => _launchURL(context, newsList[index]['link']!),
          );
        },
      ),
    );
  }
}

// ==========================================
// 5. أداة رسم النص المنحني (Curved Text)
// ==========================================
class CurvedText extends StatelessWidget {
  final String text;
  final TextStyle textStyle;

  const CurvedText({super.key, required this.text, required this.textStyle});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 300,
      height: 80,
      child: CustomPaint(
        painter: _CurvedTextPainter(text: text, textStyle: textStyle),
      ),
    );
  }
}

class _CurvedTextPainter extends CustomPainter {
  final String text;
  final TextStyle textStyle;

  _CurvedTextPainter({required this.text, required this.textStyle});

  @override
  void paint(Canvas canvas, Size size) {
    final textPainter = TextPainter(
      text: TextSpan(text: text, style: textStyle),
      textDirection: TextDirection.rtl,
    );
    textPainter.layout();

    final path = Path()
      ..moveTo(0, size.height / 2)
      ..quadraticBezierTo(size.width / 2, -20, size.width, size.height / 2);

    for (int i = 0; i < text.length; i++) {
      final textSpan = TextSpan(text: text[i], style: textStyle);
      final tp = TextPainter(text: textSpan, textDirection: TextDirection.rtl);
      tp.layout();

      final metrics = path.computeMetrics().first;
      final offset = metrics.length / (text.length + 1) * (i + 1);
      final tangent = metrics.getTangentForOffset(offset);
      if (tangent != null) {
        canvas.save();
        canvas.translate(tangent.position.dx, tangent.position.dy);
        canvas.rotate(tangent.angle);
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
