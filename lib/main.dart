import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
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
        final user = snapshot.data;
        if (user == null) return const LoginScreen();
        if (!user.emailVerified) return const VerifyEmailScreen();
        return const PhoneSetupGate();
      },
    );
  }
}

/// بوابة التأكد من أن المستخدم ربط رقم هاتفه بحسابه (حتى لو دخل بجوجل)
class PhoneSetupGate extends StatefulWidget {
  const PhoneSetupGate({super.key});
  @override
  State<PhoneSetupGate> createState() => _PhoneSetupGateState();
}

class _PhoneSetupGateState extends State<PhoneSetupGate> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _countryCode = '+967';
  bool _saving = false;

  final List> _codes = const [
    {'code': '+967', 'label': '🇾🇪 +967'},
    {'code': '+968', 'label': '🇴🇲 +968'},
    {'code': '+966', 'label': '🇸🇦 +966'},
    {'code': '+971', 'label': '🇦🇪 +971'},
    {'code': '+974', 'label': '🇶🇦 +974'},
    {'code': '+965', 'label': '🇰🇼 +965'},
    {'code': '+20', 'label': '🇪🇬 +20'},
    {'code': '+60', 'label': '🇲🇾 +60'},
  ];

  String _cleanDigits(String raw) => raw.replaceAll(RegExp(r'[^0-9]'), '');

  Future<void> _savePhoneProfile() async {
    final user = FirebaseAuth.instance.currentUser!;
    final localDigits = _cleanDigits(_phoneCtrl.text.trim());
    if (localDigits.length < 7) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء إدخال رقم هاتف صحيح'), backgroundColor: Colors.red),
      );
      return;
    }
    setState(() => _saving = true);
    final codeDigits = _cleanDigits(_countryCode);
    final noLeadingZero = localDigits.startsWith('0') ? localDigits.substring(1) : localDigits;
    final fullPhone = '+$codeDigits$noLeadingZero';
    final displayName = _nameCtrl.text.trim().isNotEmpty
        ? _nameCtrl.text.trim()
        : (user.displayName ?? user.email?.split('@').first ?? 'مستخدم صلالة');

    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'email': user.email ?? '',
      'name': displayName,
      'phone': fullPhone,
      'localPhone': noLeadingZero,
      'photoUrl': user.photoURL ?? '',
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFFD4AF37))));
        }
        final data = snap.data?.data() as Map<String, dynamic>?;
        final hasPhone = data != null && (data['phone'] ?? '').toString().isNotEmpty;
        if (hasPhone) return const HomeScreen();

        if (_nameCtrl.text.isEmpty && (user.displayName ?? '').isNotEmpty) {
          _nameCtrl.text = user.displayName!;
        }

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              title: const Text('إكمال بيانات الحساب', style: TextStyle(color: Color(0xFFD4AF37))),
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout, color: Colors.white54),
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    await GoogleSignIn().signOut();
                  },
                ),
              ],
            ),
            body: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.phone_android, size: 64, color: Color(0xFFD4AF37)),
                    const SizedBox(height: 16),
                    const Text(
                      'اربط رقم جوالك ليتعرف عليك أصدقاؤك في جهات الاتصال',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'الاسم الظاهر للآخرين',
                        labelStyle: TextStyle(color: Colors.white70),
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFD4AF37))),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            textDirection: TextDirection.ltr,
                            decoration: const InputDecoration(
                              labelText: 'رقم الجوال',
                              hintText: '77XXXXXXX',
                              labelStyle: TextStyle(color: Colors.white70),
                              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFD4AF37))),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        DropdownButton<String>(
                          value: _countryCode,
                          dropdownColor: const Color(0xFF141418),
                          items: _codes.map((c) => DropdownMenuItem(value: c['code'], child: Text(c['label']!))).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _countryCode = val);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    _saving
                        ? const CircularProgressIndicator(color: Color(0xFFD4AF37))
                        : ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFD4AF37),
                              foregroundColor: Colors.black,
                              minimumSize: const Size(double.infinity, 50),
                            ),
                            onPressed: _savePhoneProfile,
                            child: const Text('حفظ ومتابعة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// شاشة التحقق عبر الرابط المرسل إلى البريد الإلكتروني
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});
  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _checking = false;
  bool _sending = false;

  Future<void> _checkVerified() async {
    setState(() => _checking = true);
    try {
      await FirebaseAuth.instance.currentUser?.reload();
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && user.emailVerified) {
        if (!mounted) return;
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const PhoneSetupGate()));
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لم يتم تأكيد الرابط بعد؛ افتح بريدك واضغط على رابط التفعيل أولاً'), backgroundColor: Colors.orange),
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _resendEmail() async {
    setState(() => _sending = true);
    try {
      await FirebaseAuth.instance.currentUser?.sendEmailVerification();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال رابط التفعيل إلى بريدك الإلكتروني بنجاح'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.white54),
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
              },
            )
          ],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.mark_email_unread_outlined, size: 80, color: Color(0xFFD4AF37)),
                const SizedBox(height: 20),
                const Text('تأكيد البريد الإلكتروني', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37))),
                const SizedBox(height: 12),
                Text(
                  'أرسلنا رابط تفعيل رسمي إلى بريدك:\n$email\n\nافتح الرسالة في Gmail واضغط على الرابط ثم عد واضغط زر التأكيد أدناه.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.6),
                ),
                const SizedBox(height: 30),
                _checking
                    ? const CircularProgressIndicator(color: Color(0xFFD4AF37))
                    : ElevatedButton.icon(
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('تم التأكيد، ادخل الآن', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD4AF37),
                          foregroundColor: Colors.black,
                          minimumSize: const Size(double.infinity, 50),
                        ),
                        onPressed: _checkVerified,
                      ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: _sending ? null : _resendEmail,
                  child: Text(_sending ? 'جاري الإرسال...' : 'إعادة إرسال رابط التفعيل', style: const TextStyle(color: Color(0xFFD4AF37))),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);

  bool _isRegisterMode = false;
  bool _isLoading = false;
  String _countryCode = '+967';

  final List> _codes = const [
    {'code': '+967', 'label': '🇾🇪 +967'},
    {'code': '+968', 'label': '🇴🇲 +968'},
    {'code': '+966', 'label': '🇸🇦 +966'},
    {'code': '+971', 'label': '🇦🇪 +971'},
    {'code': '+974', 'label': '🇶🇦 +974'},
    {'code': '+965', 'label': '🇰🇼 +965'},
    {'code': '+20', 'label': '🇪🇬 +20'},
    {'code': '+60', 'label': '🇲🇾 +60'},
  ];

  String _cleanDigits(String raw) => raw.replaceAll(RegExp(r'[^0-9]'), '');

  void _showMsg(String msg, {Color color = Colors.red}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color, duration: const Duration(seconds: 5)),
    );
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      return _showMsg('اكتب بريدك الإلكتروني أولاً ثم اضغط نسيت كلمة المرور');
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) _showMsg('تم إرسال رابط تغيير كلمة المرور إلى بريدك الإلكتروني ($email)', color: Colors.green);
    } catch (e) {
      if (mounted) _showMsg('خطأ في استعادة كلمة المرور: $e');
    }
  }

  Future<void> _login() async {
    if (_emailController.text.trim().isEmpty || _passController.text.trim().isEmpty) {
      return _showMsg('الرجاء إدخال البريد الإلكتروني وكلمة المرور');
    }
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passController.text.trim(),
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        if (e.code == 'invalid-credential' || e.code == 'wrong-password' || e.code == 'user-not-found') {
          _showMsg('البريد أو كلمة المرور غير صحيحة؛ إذا لم تنشئ حساباً اختر (إنشاء حساب جديد) أو اضغط (نسيت كلمة المرور)');
        } else {
          _showMsg('خطأ: ${e.message}');
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _register() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final pass = _passController.text.trim();
    final localDigits = _cleanDigits(_phoneController.text.trim());

    if (name.isEmpty || email.isEmpty || pass.length < 6 || localDigits.length < 7) {
      return _showMsg('يرجى إدخال الاسم، رقم الجوال، البريد، وكلمة مرور من 6 أحرف/أرقام على الأقل');
    }

    setState(() => _isLoading = true);
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: pass);
      final user = cred.user!;
      await user.updateDisplayName(name);

      final codeDigits = _cleanDigits(_countryCode);
      final noLeadingZero = localDigits.startsWith('0') ? localDigits.substring(1) : localDigits;
      final fullPhone = '+$codeDigits$noLeadingZero';

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': email,
        'name': name,
        'phone': fullPhone,
        'localPhone': noLeadingZero,
        'photoUrl': '',
        'isOnline': true,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await user.sendEmailVerification();
      if (mounted) {
        _showMsg('تم إنشاء الحساب وإرسال رابط التفعيل إلى بريدك الإلكتروني', color: Colors.green);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        if (e.code == 'email-already-in-use') {
          _showMsg('هذا البريد مسجل مسبقاً؛ بدّل إلى (تسجيل الدخول) أو اضغط (نسيت كلمة المرور)');
        } else {
          _showMsg('خطأ في التسجيل: ${e.message}');
        }
      }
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
      await FirebaseAuth.instance.signInWithCredential(credential);
    } catch (e) {
      if (mounted) {
        if (e.toString().contains('ApiException: 10')) {
          _showMsg('يرجى إضافة بصمة SHA-1 في إعدادات Firebase لتفعيل دخول جوجل');
        } else {
          _showMsg('خطأ في جوجل: $e');
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text("صلالة للمحاسبة والشات", style: GoogleFonts.cairo(fontSize: 26, fontWeight: FontWeight.bold, color: const Color(0xFFD4AF37))),
                const SizedBox(height: 14),
                const Icon(Icons.diamond_outlined, size: 55, color: Color(0xFFD4AF37)),
                const SizedBox(height: 20),
                // أزرار التبديل بين الدخول والتسجيل الجديد
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: !_isRegisterMode ? const Color(0xFFD4AF37) : Colors.transparent,
                          foregroundColor: !_isRegisterMode ? Colors.black : const Color(0xFFD4AF37),
                          side: const BorderSide(color: Color(0xFFD4AF37)),
                        ),
                        onPressed: () => setState(() => _isRegisterMode = false),
                        child: const Text('تسجيل الدخول', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isRegisterMode ? const Color(0xFFD4AF37) : Colors.transparent,
                          foregroundColor: _isRegisterMode ? Colors.black : const Color(0xFFD4AF37),
                          side: const BorderSide(color: Color(0xFFD4AF37)),
                        ),
                        onPressed: () => setState(() => _isRegisterMode = true),
                        child: const Text('حساب جديد', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (_isRegisterMode) ...[
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'الاسم الكامل',
                      labelStyle: TextStyle(color: Colors.white70),
                      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFD4AF37))),
                    ),
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          textDirection: TextDirection.ltr,
                          decoration: const InputDecoration(
                            labelText: 'رقم الجوال (لجهات الاتصال)',
                            hintText: '77XXXXXXX',
                            labelStyle: TextStyle(color: Colors.white70),
                            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFD4AF37))),
                          ),
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 10),
                      DropdownButton<String>(
                        value: _countryCode,
                        dropdownColor: const Color(0xFF141418),
                        items: _codes.map((c) => DropdownMenuItem(value: c['code'], child: Text(c['label']!))).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _countryCode = val);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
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
                if (!_isRegisterMode)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: _resetPassword,
                      child: const Text('نسيت كلمة المرور؟', style: TextStyle(color: Color(0xFFD4AF37), fontSize: 13)),
                    ),
                  )
                else
                  const SizedBox(height: 20),
                _isLoading
                    ? const CircularProgressIndicator(color: Color(0xFFD4AF37))
                    : ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD4AF37),
                          foregroundColor: Colors.black,
                          minimumSize: const Size(double.infinity, 50),
                        ),
                        onPressed: _isRegisterMode ? _register : _login,
                        child: Text(
                          _isRegisterMode ? 'تسجيل وإرسال رابط التفعيل للبريد' : 'دخول',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                const SizedBox(height: 18),
                const Text("أو", style: TextStyle(color: Colors.white54)),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  icon: const Icon(Icons.g_mobiledata, size: 32, color: Colors.blue),
                  label: const Text('الدخول السريع بحساب جوجل', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
                  onPressed: _isLoading ? null : _signInWithGoogle,
                ),
              ],
            ),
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
        title: Text(user?.displayName ?? user?.email ?? '', style: const TextStyle(fontSize: 14, color: Color(0xFFD4AF37))),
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
  Map<String, String> _phoneToContactName = {};

  @override
  void initState() {
    super.initState();
    _youtubeController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse('https://m.youtube.com'));
    _syncDeviceContacts();
  }

  String _normalizeLastDigits(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length >= 9) return digits.substring(digits.length - 9);
    return digits;
  }

  Future<void> _syncDeviceContacts() async {
    try {
      if (await FlutterContacts.requestPermission(readonly: true)) {
        final contacts = await FlutterContacts.getContacts(withProperties: true);
        final Map<String, String> map = {};
        for (final c in contacts) {
          for (final p in c.phones) {
            final key = _normalizeLastDigits(p.number);
            if (key.length >= 7 && c.displayName.isNotEmpty) {
              map[key] = c.displayName;
            }
          }
        }
        if (mounted) setState(() => _phoneToContactName = map);
      }
    } catch (_) {}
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
            IconButton(icon: const Icon(Icons.sync, color: Colors.white), tooltip: 'تحديث جهات الاتصال', onPressed: _syncDeviceContacts),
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
                      final phone = (data['phone'] ?? '').toString();
                      final normKey = _normalizeLastDigits(phone);
                      // الأولوية للاسم المحفوظ في جهات اتصال جوالك، ثم الاسم المسجل في التطبيق
                      final contactName = _phoneToContactName[normKey];
                      final displayName = contactName ?? (data['name'] ?? data['email'] ?? 'مستخدم');
                      final subtitleText = phone.isNotEmpty ? phone : (data['email'] ?? '');
                      final photoUrl = (data['photoUrl'] ?? '').toString();

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF075E54),
                          backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                          child: photoUrl.isEmpty ? Text(displayName[0].toUpperCase(), style: const TextStyle(color: Colors.white)) : null,
                        ),
                        title: Row(
                          children: [
                            Expanded(child: Text(displayName, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87))),
                            if (contactName != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: const Color(0xFF25D366).withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                                child: const Text('جهة اتصال', style: TextStyle(fontSize: 10, color: Color(0xFF075E54), fontWeight: FontWeight.bold)),
                              ),
                          ],
                        ),
                        subtitle: Text(subtitleText, textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => ChatRoomScreen(receiverEmail: displayName, receiverId: users[index].id)),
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
          onPressed: _syncDeviceContacts,
          child: const Icon(Icons.contacts, color: Colors.white),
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
