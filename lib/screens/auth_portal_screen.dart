import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthPortalScreen extends StatefulWidget {
  const AuthPortalScreen({Key? key}) : super(key: key);

  @override
  State<AuthPortalScreen> createState() => _AuthPortalScreenState();
}

class _AuthPortalScreenState extends State<AuthPortalScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final _formKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();

  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _isArabic = true;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _resetEmailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _resetEmailController.dispose();
    super.dispose();
  }

  // التبديل بين اللغتين
  void _toggleLanguage() {
    setState(() {
      _isArabic = !_isArabic;
    });
  }

  // دالة تسجيل الدخول / إنشاء حساب
  Future<void> _submitAuth() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (_isLogin) {
        // تسجيل الدخول
        UserCredential userCredential = await _auth.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

        if (userCredential.user != null) {
          // التحقق من تأكيد البريد الإلكتروني
          if (!userCredential.user!.emailVerified) {
            await userCredential.user!.sendEmailVerification();
            _showSnackBar(
              _isArabic
                  ? 'يرجى تأكيد حسابك من الرابط المرسل لبريدك الإلكتروني.'
                  : 'Please verify your email via the link sent to your inbox.',
              isError: true,
            );
          } else {
            _navigateToHome();
          }
        }
      } else {
        // إنشاء حساب جديد
        UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

        User? user = userCredential.user;
        if (user != null) {
          // تحديث بيانات المستخدم في Firestore وحفظ رقم الهاتف لمطابقة جهات الاتصال لاحقاً
          await _firestore.collection('users').doc(user.uid).set({
            'uid': user.uid,
            'name': _nameController.text.trim(),
            'email': _emailController.text.trim(),
            'phone': _phoneController.text.trim(),
            'role': 'owner', // المالك الافتراضي للشركة
            'companyId': user.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });

          // إنشاء سجل شركة أساسي مرتبط بالمستخدم
          await _firestore.collection('companies').doc(user.uid).set({
            'companyId': user.uid,
            'companyName': _isArabic ? 'شركة ${_nameController.text.trim()}' : "${_nameController.text.trim()}'s Company",
            'ownerId': user.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });

          // إرسال بريد التحقق
          await user.sendEmailVerification();

          _showVerificationDialog();
          setState(() {
            _isLogin = true;
          });
        }
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = _isArabic ? 'حدث خطأ في المصادقة.' : 'Authentication error.';
      if (e.code == 'user-not-found') {
        errorMessage = _isArabic ? 'البريد الإلكتروني غير مسجل.' : 'No user found for this email.';
      } else if (e.code == 'wrong-password') {
        errorMessage = _isArabic ? 'كلمة المرور غير صحيحة.' : 'Wrong password.';
      } else if (e.code == 'email-already-in-use') {
        errorMessage = _isArabic ? 'البريد الإلكتروني مستخدم بالفعل.' : 'Email is already in use.';
      } else if (e.code == 'weak-password') {
        errorMessage = _isArabic ? 'كلمة المرور ضعيفة جداً.' : 'The password provided is too weak.';
      }
      _showSnackBar(errorMessage, isError: true);
    } catch (e) {
      _showSnackBar(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // استعادة كلمة المرور
  Future<void> _resetPassword() async {
    if (!_resetFormKey.currentState!.validate()) return;

    try {
      await _auth.sendPasswordResetEmail(email: _resetEmailController.text.trim());
      Navigator.pop(context);
      _showSnackBar(
        _isArabic
            ? 'تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني.'
            : 'Password reset link sent to your email.',
        isError: false,
      );
      _resetEmailController.clear();
    } catch (e) {
      _showSnackBar(
        _isArabic ? 'فشل إرسال الرابط، تحقق من البريد المدخل.' : 'Failed to send reset link.',
        isError: true,
      );
    }
  }

  // عرض نافذة نسيت كلمة المرور الفخمة
  void _showForgotPasswordDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            top: 24,
            left: 24,
            right: 24,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFF101014),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: Color(0xD4AF374D), width: 1.5),
            ),
          ),
          child: Form(
            key: _resetFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 50,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  _isArabic ? 'هل نسيت كلمة المرور؟' : 'Forgot Password?',
                  style: GoogleFonts.cairo(
                    color: const Color(0xFFD4AF37),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isArabic
                      ? 'أدخل بريدك الإلكتروني وسنرسل لك رابطاً لإعادة تعيين كلمة المرور فوراً.'
                      : 'Enter your email and we will send you a link to reset your password.',
                  style: GoogleFonts.cairo(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _resetEmailController,
                  style: GoogleFonts.cairo(color: Colors.white),
                  keyboardType: TextInputType.emailAddress,
                  validator: (val) => val == null || !val.contains('@')
                      ? (_isArabic ? 'أدخل بريداً إلكترونياً صحيحاً' : 'Enter a valid email')
                      : null,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFFD4AF37)),
                    labelText: _isArabic ? 'البريد الإلكتروني' : 'Email Address',
                    labelStyle: GoogleFonts.cairo(color: Colors.white54),
                    filled: true,
                    fillColor: const Color(0xFF16161C),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.white12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFD4AF37)),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFD4AF37), Color(0xFFA88425)],
                    ),
                  ),
                  child: ElevatedButton(
                    onPressed: _resetPassword,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      _isArabic ? 'إرسال رابط الاستعادة' : 'Send Reset Link',
                      style: GoogleFonts.cairo(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // نافذة التحقق من البريد بعد التسجيل
  void _showVerificationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF101014),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFD4AF37), width: 1),
        ),
        title: Text(
          _isArabic ? 'تأكيد الحساب' : 'Verify Your Account',
          style: GoogleFonts.cairo(color: const Color(0xFFD4AF37), fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        content: Text(
          _isArabic
              ? 'تم إرسال رسالة تأكيد إلى بريدك الإلكتروني. يرجى الضغط على الرابط في الرسالة لتفعيل حسابك قبل تسجيل الدخول.'
              : 'A verification email has been sent. Please verify your email link before logging in.',
          style: GoogleFonts.cairo(color: Colors.white70, fontSize: 14),
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              _isArabic ? 'تم' : 'Done',
              style: GoogleFonts.cairo(color: const Color(0xFFD4AF37), fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.cairo(color: Colors.white),
        ),
        backgroundColor: isError ? Colors.red.shade800 : const Color(0xFFD4AF37),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _navigateToHome() {
    Navigator.pushReplacementNamed(context, '/home');
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0C),
      body: Stack(
        children: [
          // خلفية بإضاءة ذهبية متدرجة
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFD4AF37).withOpacity(0.12),
                blurRadius: 120,
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            right: -50,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFD4AF37).withOpacity(0.08),
                blurRadius: 100,
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // شريط اللغة العلوي
                  Align(
                    alignment: _isArabic ? Alignment.topLeft : Alignment.topRight,
                    child: InkWell(
                      onTap: _toggleLanguage,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD4AF37).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFD4AF37).withOpacity(0.4), width: 1),
                        ),
                        child: Text(
                          _isArabic ? 'English' : 'العربية',
                          style: GoogleFonts.cairo(
                            color: const Color(0xFFD4AF37),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // الشعار الذهبي الفخم لـ صلالة
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFD4AF37), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFD4AF37).withOpacity(0.2),
                          blurRadius: 20,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.account_balance_wallet_outlined,
                        color: Color(0xFFD4AF37),
                        size: 36,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isArabic ? 'صَلالة' : 'SALALAH',
                    style: GoogleFonts.cairo(
                      color: const Color(0xFFD4AF37),
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  Text(
                    _isArabic
                        ? 'المنصة العالمية للمحاسبة والدردشة'
                        : 'International Accounting & Chat Portal',
                    style: GoogleFonts.cairo(
                      color: Colors.white54,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 32),

                  // صندوق الزجاج المظلل (Glassmorphic Container)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Container(
                        padding: const EdgeInsets.all(22.0),
                        decoration:
