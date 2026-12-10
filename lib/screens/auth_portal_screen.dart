import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../widgets/forgot_password_sheet.dart';

class AuthPortalScreen extends StatefulWidget {
  const AuthPortalScreen({super.key});

  @override
  State<AuthPortalScreen> createState() => _AuthPortalScreenState();
}

class _AuthPortalScreenState extends State<AuthPortalScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _isArabic = true;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final AuthResult result = _isLogin
        ? await AuthService.instance.signIn(
            email: _emailController.text,
            password: _passwordController.text,
            isArabic: _isArabic,
          )
        : await AuthService.instance.signUp(
            name: _nameController.text,
            phone: _phoneController.text,
            email: _emailController.text,
            password: _passwordController.text,
            isArabic: _isArabic,
          );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success && !result.needsVerification) {
      Navigator.pushReplacementNamed(context, '/home');
    } else if (result.success && result.needsVerification) {
      _showVerificationDialog();
      setState(() => _isLogin = true);
    } else if (result.message != null) {
      _showSnackBar(result.message!, isError: true);
    }
  }

  void _openForgotPassword() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ForgotPasswordSheet(
        isArabic: _isArabic,
        onResult: (msg, isError) => _showSnackBar(msg, isError: isError),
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
        content: Text(message, style: GoogleFonts.cairo(color: Colors.white)),
        backgroundColor:
            isError ? Colors.red.shade800 : const Color(0xFFD4AF37),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0C),
      body: Stack(
        children: [
          _buildGlow(top: -100, left: -100, size: 300, blur: 120),
          _buildGlow(bottom: -50, right: -50, size: 250, blur: 100),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  _buildLanguageToggle(),
                  const SizedBox(height: 20),
                  _buildHeader(),
                  const SizedBox(height: 32),
                  _buildAuthCard(),
                  const SizedBox(height: 24),
                  _buildBottomSwitch(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlow({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required double size,
    required double blur,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x14D4AF37),
          boxShadow: [
            BoxShadow(
              color: const Color(0x1FD4AF37),
              blurRadius: blur,
              spreadRadius: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageToggle() {
    return Align(
      alignment: _isArabic ? Alignment.topLeft : Alignment.topRight,
      child: InkWell(
        onTap: () => setState(() => _isArabic = !_isArabic),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: const Color.fromRGBO(212, 175, 55, 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color.fromRGBO(212, 175, 55, 0.4),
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
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFD4AF37), width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(212, 175, 55, 0.2),
                blurRadius: 20,
                spreadRadius: 1,
              ),
            ],
          ),
          child: const Icon(
            Icons.account_balance_wallet_outlined,
            color: Color(0xFFD4AF37),
            size: 36,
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
          style: GoogleFonts.cairo(color: Colors.white54, fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildAuthCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(22),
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
                _buildTabSwitcher(),
                const SizedBox(height: 24),
                if (!_isLogin) ...[
                  _buildFieldLabel(_isArabic ? 'الاسم الكامل' : 'Full Name'),
                  TextFormField(
                    controller: _nameController,
                    style: GoogleFonts.cairo(color: Colors.white),
                    validator: (val) => val == null || val.trim().isEmpty
                        ? (_isArabic ? 'أدخل الاسم الكامل' : 'Enter full name')
                        : null,
                    decoration: _inputDecoration(
                      Icons.person_outline,
                      _isArabic ? 'الاسم واللقب' : 'John Doe',
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFieldLabel(_isArabic ? 'رقم الهاتف' : 'Phone Number'),
                  TextFormField(
                    controller: _phoneController,
                    style: GoogleFonts.cairo(color: Colors.white),
                    keyboardType: TextInputType.phone,
                    validator: (val) => val == null || val.trim().length < 7
                        ? (_isArabic
                            ? 'أدخل رقم هاتف صحيح'
                            : 'Enter valid phone')
                        : null,
                    decoration: _inputDecoration(
                      Icons.phone_outlined,
                      '+967 77xxxxxxx',
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                _buildFieldLabel(
                  _isArabic ? 'البريد الإلكتروني' : 'Email Address',
                ),
                TextFormField(
                  controller: _emailController,
                  style: GoogleFonts.cairo(color: Colors.white),
                  keyboardType: TextInputType.emailAddress,
                  validator: (val) => val == null || !val.contains('@')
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
                _buildFieldLabel(_isArabic ? 'كلمة المرور' : 'Password'),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  style: GoogleFonts.cairo(color: Colors.white),
                  validator: (val) => val == null || val.length < 6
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
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
                if (_isLogin)
                  Align(
                    alignment: _isArabic
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: TextButton(
                      onPressed: _openForgotPassword,
                      child: Text(
                        _isArabic ? 'هل نسيت كلمة المرور؟' : 'Forgot Password?',
                        style: GoogleFonts.cairo(
                          color: const Color(0xFFD4AF37),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                _buildPrimaryButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0A0C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          _buildTabItem(
            title: _isArabic ? 'تسجيل الدخول' : 'Sign In',
            active: _isLogin,
            onTap: () => setState(() => _isLogin = true),
          ),
          _buildTabItem(
            title: _isArabic ? 'إنشاء حساب' : 'Create Account',
            active: !_isLogin,
            onTap: () => setState(() => _isLogin = false),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem({
    required String title,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF22222A) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: active
                ? Border.all(color: const Color.fromRGBO(212, 175, 55, 0.3))
                : null,
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              color: active ? const Color(0xFFD4AF37) : Colors.white60,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: GoogleFonts.cairo(color: Colors.white70, fontSize: 12),
      ),
    );
  }

  Widget _buildPrimaryButton() {
    return Container(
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
          colors: [Color(0xFFD4AF37), Color(0xFFA88425)],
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
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _isLogin
                        ? (_isArabic ? 'تسجيل الدخول  •  SIGN IN' : 'SIGN IN')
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
    );
  }

  Widget _buildBottomSwitch() {
    return GestureDetector(
      onTap: () => setState(() => _isLogin = !_isLogin),
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          text: _isLogin
              ? (_isArabic ? 'ليس لديك حساب؟ ' : "Don't have an account? ")
              : (_isArabic ? 'لديك حساب بالفعل؟ ' : 'Already have an account? '),
          style: GoogleFonts.cairo(color: Colors.white54, fontSize: 12),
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
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD4AF37), width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
      ),
    );
  }
}
