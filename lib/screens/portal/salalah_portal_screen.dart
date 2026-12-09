import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/screens/accounting/accounting_home_screen.dart';
import 'package:salalahapp/screens/chat/salalah_chat_screen.dart';
import 'package:salalahapp/services/accounting_service.dart';
import 'package:salalahapp/services/firestore_accounting_service.dart';

class SalalahAuthScreen extends StatefulWidget {
  const SalalahAuthScreen({super.key});

  @override
  State<SalalahAuthScreen> createState() => _SalalahAuthScreenState();
}

class _SalalahAuthScreenState extends State<SalalahAuthScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  bool _isLoginMode = true;
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _showMsg(String msg, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            isError ? const Color(0xFFB83232) : const Color(0xFF1F8A5B),
      ),
    );
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      _showMsg('يرجى إدخال بريد إلكتروني صحيح.');
      return;
    }
    if (password.length < 6) {
      _showMsg('كلمة المرور يجب أن تكون 6 أحرف على الأقل.');
      return;
    }
    if (!_isLoginMode && name.isEmpty) {
      _showMsg('يرجى إدخال الاسم الكامل.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      if (_isLoginMode) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        final user = cred.user;
        if (user != null) {
          await user.updateDisplayName(name);
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set({
            'uid': user.uid,
            'name': name,
            'email': email,
            'phone': phone,
            'role': 'owner',
            'createdAt': DateTime.now().toIso8601String(),
          }, SetOptions(merge: true));
        }
      }
    } on FirebaseAuthException catch (e) {
      String msg = 'تعذر إتمام العملية: \${e.message}';
      if (e.code == 'user-not-found') {
        msg = 'هذا البريد الإلكتروني غير مسجل.';
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        msg = 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
      } else if (e.code == 'email-already-in-use') {
        msg = 'هذا البريد الإلكتروني مسجل مسبقاً.';
      } else if (e.code == 'operation-not-allowed') {
        msg = 'يرجى تفعيل الدخول بالبريد الإلكتروني من لوحة Firebase.';
      }
      _showMsg(msg);
    } catch (e) {
      _showMsg('حدث خطأ غير متوقع: \$e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A0C),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFFD4AF37), Color(0xFF8C6B1F)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFD4AF37).withOpacity(0.35),
                              blurRadius: 20
