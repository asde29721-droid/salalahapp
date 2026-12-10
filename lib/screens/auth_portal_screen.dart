import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AuthPortalScreen extends StatefulWidget {
  const AuthPortalScreen({super.key});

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

  void _toggleLanguage() {
    setState(() {
      _isArabic = !_isArabic;
    });
  }

  Future<void> _submitAuth() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (_isLogin) {
        final UserCredential userCredential =
            await _auth.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

        final User? user = userCredential.user;
        if (user != null) {
          if (!user.emailVerified) {
            await user.sendEmailVerification();
            if (!mounted) return;
            _showSnackBar(
              _isArabic
                  ? 'يرجى تأكيد حسابك من الرابط المرسل لبريدك الإلكتروني.'
                  : 'Please verify your email via the link sent to your inbox.',
              isError: true,
            );
          } else {
            if (!mounted) return;
            _navigateToHome();
          }
        }
      } else {
        final UserCredential userCredential =
            await _auth.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

        final User? user = userCredential.user;
        if (user != null) {
          await _firestore.collection('users').doc(user.uid).set({
            'uid': user.uid,
            'name': _nameController.text.trim(),
            'email': _emailController.text.trim(),
            'phone': _phoneController.text.trim(),
            'role': 'owner',
            'companyId': user.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });

          await _firestore.collection('companies').doc(user.uid).set({
            'companyId': user.uid,
            'companyName': _isArabic
                ? 'شركة ${_nameController.text.trim()}'
                : "${_nameController.text.trim()}'s Company",
            'ownerId': user.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });

          await user.sendEmailVerification();

          if (!mounted) return;
          _showVerificationDialog();
          setState(() {
            _isLogin = true;
          });
        }
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage =
          _isArabic ? 'حدث خطأ في المصادقة.' : 'Authentication error.';
      if (e.code == 'user-not-found') {
        errorMessage = _isArabic
            ? 'البريد الإلكتروني غير مسجل.'
            : 'No user found for this email.';
      } else if (e.code == 'wrong-password') {
        errorMessage =
            _isArabic ? 'كلمة المرور غير صحيحة.' : 'Wrong password.';
      } else if (e.code == 'email-already-in-use') {
        errorMessage = _isArabic
            ? 'البريد الإلكتروني مستخدم بالفعل.'
            : 'Email is already in use.';
      } else if (e.code == 'weak-password') {
        errorMessage = _isArabic
            ? 'كلمة المرور ضعيفة جداً.'
            : 'The password provided is too weak.';
      }
      if (mounted) {
        _showSnackBar(errorMessage, isError: true);
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(e.toString(), isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword(BuildContext sheetContext) async {
    if (!_resetFormKey.currentState!.validate()) return;

    try {
      await _auth.sendPasswordResetEmail(
        email: _resetEmailController.text.trim(),
      );
      if (sheetContext.mounted) {
        Navigator.pop(sheetContext);
      }
      if (!mounted) return;
      _showSnackBar(
        _isArabic
            ? 'تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني.'
            : 'Password reset link sent to your email.',
        isError: false,
      );
      _resetEmailController.clear();
    } catch (e) {
      if (!mounted) return;
      _showSnackBar(
        _isArabic
            ? 'فشل إرسال الرابط، تحقق من البريد المدخل.'
            : 'Failed to send reset link.',
        isError: true,
      );
    }
  }

  void _showForgotPasswordDialog() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
            top: 24,
            left: 24,
            right: 24,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFF101014),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: Color(0x66D4AF37), width: 1.5),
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
                      ? (_isArabic
                          ? 'أدخل بريداً إلكترونياً صحيحاً'
                          : 'Enter a valid email')
                      : null,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(
                      Icons.email_outlined,
                      color: Color(0xFFD4AF37),
                    ),
                    labelText:
                        _isArabic ? 'البريد الإلكتروني' : 'Email Address',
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
                    onPressed: () => _resetPassword(sheetContext),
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

  void _showVerificationDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF101014),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFD4AF37), width: 1),
        ),
        title: Text(
          _isArabic ? 'تأكيد الحساب' : 'Verify Your Account',
          style: GoogleFonts.cairo(
            color: const Color(0xFFD4AF37),
            fontWeight: FontWeight.bold,
          ),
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
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              _isArabic ? 'تم' : 'Done',
              style: GoogleFonts.cairo(
                color: const Color(0xFFD4AF37),
                fontWeight: FontWeight.bold,
              ),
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
        backgroundColor:
            isError ? Colors.red.shade800 : const Color(0xFFD4AF37),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _navigateToHome() {
    Navigator.pushReplacementNamed(context, '/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0C),
      body: Stack(
        children: [
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x14D4AF37),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x1FD4AF37),
                    blurRadius: 120,
                    spreadRadius: 20,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            right: -50,
            child: Container(
              width: 250,
              height: 250,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x10D4AF37),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x14D4AF37),
                    blurRadius: 100,
                    spreadRadius: 15,
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Align(
                    alignment:
                        _isArabic ? Alignment.topLeft : Alignment.topRight,
                    child: InkWell(
                      onTap: _toggleLanguage,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color.fromRGBO(212, 175, 55, 0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color.fromRGBO(212, 175, 55, 0.4),
                            width: 1,
                          ),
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
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFD4AF37),
                        width: 1.5,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color.fromRGBO(212, 175, 55, 0.2),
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
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Container(
                        padding: const EdgeInsets.all(22.0),
                        decoration: BoxDecoration(
                          color: const Color.fromRGBO(20, 20, 25, 0.75),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: const Color.fromRGBO(212, 175, 55, 0.25),
                            width: 1.2,
                          ),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0A0A0C),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: Colors.white10),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () =>
                                            setState(() => _isLogin = true),
                                        child: AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 250),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _isLogin
                                                ? const Color(0xFF22222A)
                                                : Colors.transparent,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: _isLogin
                                                ? Border.all(
                                                    color: const Color.fromRGBO(
                                                      212,
                                                      175,
                                                      55,
                                                      0.3,
                                                    ),
                                                  )
                                                : null,
                                          ),
                                          child: Text(
                                            _isArabic
                                                ? 'تسجيل الدخول'
                                                : 'Sign In',
                                            textAlign: TextAlign.center,
                                            style: GoogleFonts.cairo(
                                              color: _isLogin
                                                  ? const Color(0xFFD4AF37)
                                                  : Colors.white60,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () =>
                                            setState(() => _isLogin = false),
                                        child: AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 250),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: !_isLogin
                                                ? const Color(0xFF22222A)
                                                : Colors.transparent,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: !_isLogin
                                                ? Border.all(
                                                    color: const Color.fromRGBO(
                                                      212,
                                                      175,
                                                      55,
                                                      0.3,
                                                    ),
                                                  )
                                                : null,
                                          ),
                                          child: Text(
                                            _isArabic
                                                ? 'إنشاء حساب'
                                                : 'Create Account',
                                            textAlign: TextAlign.center,
                                            style: GoogleFonts.cairo(
                                              color: !_isLogin
                                                  ? const Color(0xFFD4AF37)
                                                  : Colors.white60,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                              if (!_isLogin) ...[
                                Text(
                                  _isArabic ? 'الاسم الكامل' : 'Full Name',
                                  style: GoogleFonts.cairo(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _nameController,
                                  style: GoogleFonts.cairo(color: Colors.white),
                                  validator: (val) => val == null ||
                                          val.trim().isEmpty
                                      ? (_isArabic
                                          ? 'أدخل الاسم الكامل'
                                          : 'Enter your full name')
                                      : null,
                                  decoration: _inputDecoration(
                                    Icons.person_outline,
                                    _isArabic ? 'الاسم واللقب' : 'John Doe',
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _isArabic ? 'رقم الهاتف' : 'Phone Number',
                                  style: GoogleFonts.cairo(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _phoneController,
                                  style: GoogleFonts.cairo(color: Colors.white),
                                  keyboardType: TextInputType.phone,
                                  validator: (val) => val == null ||
                                          val.trim().length < 7
                                      ? (_isArabic
                                          ? 'أدخل رقم هاتف صحيح'
                                          : 'Enter valid phone number')
                                      : null,
                                  decoration: _inputDecoration(
                                    Icons.phone_outlined,
                                    '+967 77xxxxxxx',
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              Text(
                                _isArabic
                                    ? 'البريد الإلكتروني'
                                    : 'Email Address',
                                style: GoogleFonts.cairo(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _emailController,
                                style: GoogleFonts.cairo(color: Colors.white),
                                keyboardType: TextInputType.emailAddress,
                                validator: (val) => val == null ||
                                        !val.contains('@')
                                    ? (_isArabic
                                        ? 'أدخل بريداً إلكترونياً صحيحاً'
                                        : 'Enter valid email')
                                    : null,
                                decoration: _inputDecoration(
                                  Icons.email_outlined,
                                  'example@email.com',
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _isArabic ? 'كلمة المرور' : 'Password',
                                style: GoogleFonts.cairo(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                style: GoogleFonts.cairo(color: Colors.white),
                                validator: (val) => val == null ||
                                        val.length < 6
                                    ? (_isArabic
                                        ? 'كلمة المرور يجب أن تكون 6 أحرف على الأقل'
                                        : 'Must be at least 6 characters')
                                    : null,
                                decoration: _inputDecoration(
                                  Icons.lock_outline,
                                  '••••••••••••',
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: Colors.white54,
                                      size: 20,
                                    ),
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                  ),
                                ),
                              ),
                              if (_isLogin)
                                Align(
                                  alignment: _isArabic
                                      ? Alignment.centerLeft
                                      : Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: _showForgotPasswordDialog,
                                    child: Text(
                                      _isArabic
                                          ? 'هل نسيت كلمة المرور؟'
                                          : 'Forgot Password?',
                                      style: GoogleFonts.cairo(
                                        color: const Color(0xFFD4AF37),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 16),
                              Container(
                                height: 54,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color.fromRGBO(212, 175, 55, 0.35),
                                      blurRadius: 16,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFD4AF37),
                                      Color(0xFFA88425),
                                    ],
                                  ),
                                ),
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _submitAuth,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            color: Colors.black,
                                            strokeWidth: 2.5,
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              _isLogin
                                                  ? (_isArabic
                                                      ? 'تسجيل الدخول  •  SIGN IN'
                                                      : 'SIGN IN')
                                                  : (_isArabic
                                                      ? 'إنشاء حساب  •  CREATE ACCOUNT'
                                                      : 'CREATE ACCOUNT'),
                                              style: GoogleFonts.cairo(
                                                color: Colors.black,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Icon(
                                              Icons.arrow_forward,
                                              color: Colors.black,
                                              size: 18,
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Row(
                                children: [
                                  const Expanded(
                                    child: Divider(color: Colors.white12),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Text(
                                      _isArabic
                                          ? 'أو تسجيل الدخول عبر'
                                          : 'Or sign in with',
                                      style: GoogleFonts.cairo(
                                        color: Colors.white38,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  const Expanded(
                                    child: Divider(color: Colors.white12),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _socialButton(
                                    icon: Icons.fingerprint,
                                    onTap: () {
                                      _showSnackBar(
                                        _isArabic
                                            ? 'بصمة الإصبع مفعّلة في جهازك'
                                            : 'Biometrics enabled on your device',
                                      );
                                    },
                                  ),
                                  const SizedBox(width: 20),
                                  _socialButton(
                                    icon: Icons.g_mobiledata,
                                    isGoogle: true,
                                    onTap: () {
                                      _showSnackBar(
                                        _isArabic
                                            ? 'جاري الاتصال بـ Google...'
                                            : 'Connecting with Google...',
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _isLogin = !_isLogin;
                      });
                    },
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        text: _isLogin
                            ? (_isArabic
                                ? 'ليس لديك حساب؟ '
                                : "Don't have an account? ")
                            : (_isArabic
                                ? 'لديك حساب بالفعل؟ '
                                : 'Already have an account? '),
                        style: GoogleFonts.cairo(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                        children: [
                          TextSpan(
                            text: _isLogin
                                ? (_isArabic ? 'إنشاء حساب جديد' : 'Sign Up')
                                : (_isArabic ? 'تسجيل الدخول' : 'Sign In'),
                            style: GoogleFonts.cairo(
                              color: const Color(0xFFD4AF37),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(
    IconData prefixIcon,
    String hintText, {
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      prefixIcon: Icon(prefixIcon, color: const Color(0xFFD4AF37), size: 20),
      suffixIcon: suffixIcon,
      hintText: hintText,
      hintStyle: GoogleFonts.cairo(color: Colors.white24, fontSize: 13),
      filled: true,
      fillColor: const Color(0xFF0D0D11),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color.fromRGBO(212, 175, 55, 0.15),
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD4AF37), width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
      ),
    );
  }

  Widget _socialButton({
    required IconData icon,
    bool isGoogle = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          color: const Color(0xFF141419),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color.fromRGBO(212, 175, 55, 0.2),
            width: 1,
          ),
        ),
        child: Center(
          child: isGoogle
              ? const Text(
                  'G',
                  style: TextStyle(
                    color: Color(0xFFD4AF37),
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                  ),
                )
              : Icon(icon, color: const Color(0xFFD4AF37), size: 26),
        ),
      ),
    );
  }
}
