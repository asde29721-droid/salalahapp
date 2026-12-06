import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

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
      home: const HomeScreen(),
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
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.diamond_outlined, size: 80, color: Color(0xFFD4AF37)),
                    const SizedBox(height: 20),
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [Color(0xFFF3E5AB), Color(0xFFD4AF37), Color(0xFFAA8220)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ).createShader(bounds),
                      child: Text(
                        'صلالة',
                        style: GoogleFonts.cairo(
                          fontSize: 60,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'نظام متكامل للمحادثة والمحاسبة',
                      style: TextStyle(color: Colors.white54, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 40),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _handleSecretTap,
                      child: _buildBottomButton(
                        title: 'صلالة للمحاسبة',
                        icon: Icons.account_balance_wallet_outlined,
                        gradientColors: const [Color(0xFFD4AF37), Color(0xFFAA8220)],
                        textColor: Colors.black,
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('جاري فتح النظام المحاسبي...')),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildBottomButton(
                      title: 'صلالة شات',
                      icon: Icons.chat_bubble_outline,
                      gradientColors: const [Color(0xFF25D366), Color(0xFF128C7E)],
                      textColor: Colors.white,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const SalalahChatScreen()),
                        );
                      },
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

  Widget _buildBottomButton({
    required String title,
    required IconData icon,
    required List<Color> gradientColors,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 140,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(25),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 45, color: textColor),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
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
// شاشة صلالة شات (محاكاة واتساب + الأزرار)
// ==========================================
class SalalahChatScreen extends StatefulWidget {
  const SalalahChatScreen({super.key});

  @override
  State<SalalahChatScreen> createState() => _SalalahChatScreenState();
}

class _SalalahChatScreenState extends State<SalalahChatScreen> {
  bool _isYoutubeOpen = false;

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
    return Scaffold(
      backgroundColor: const Color(0xFFECE5DD), // لون خلفية واتساب
      appBar: AppBar(
        backgroundColor: const Color(0xFF075E54), // لون واتساب الداكن
        title: const Text('صلالة شات', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.public, color: Colors.white),
            tooltip: 'أخبار الجزيرة',
            onPressed: () => _launchURL('https://www.aljazeera.net'),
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
          // قسم اليوتيوب (يظهر ويختفي)
          if (_isYoutubeOpen)
            Container(
              height: 250,
              width: double.infinity,
              color: Colors.black,
              child: Stack(
                children: [
                  const Center(
                    child: Text(
                      'شاشة يوتيوب المصغرة\n(سيتم دمج مشغل اليوتيوب هنا)',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  Positioned(
                    top: 5,
                    left: 5,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () {
                        setState(() {
                          _isYoutubeOpen = false;
                        });
                      },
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
    );
  }

  Widget _buildChatTile(String name, String message, String time, String avatarUrl) {
    return ListTile(
      leading: CircleAvatar(
        backgroundImage: NetworkImage(avatarUrl),
        radius: 25,
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
      subtitle: Text(message, style: TextStyle(color: Colors.grey[600])),
      trailing: Text(time, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      onTap: () {
        // سيتم فتح الدردشة لاحقاً
      },
    );
  }
}
