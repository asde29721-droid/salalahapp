import 'package:flutter/material.dart';
import 'package:salalahapp/core/phone_utils.dart';
import 'package:salalahapp/screens/portal/auth_dialogs.dart';
import 'package:salalahapp/screens/public_hub/public_hub_screens.dart';
import 'package:salalahapp/services/auth_service.dart';

class SalalahAuthScreen extends StatefulWidget {
  const SalalahAuthScreen({super.key});

  @override
  State<SalalahAuthScreen> createState() => _SalalahAuthScreenState();
}

class _SalalahAuthScreenState extends State<SalalahAuthScreen> {
  final AuthService _authService = AuthService.instance;
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  bool _isLoginMode = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String _selectedCountryCode = PhoneUtils.defaultCountryCode;
  String _selectedCountryFlag = PhoneUtils.defaultCountryFlag;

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
    if (!_isLoginMode) {
      if (name.isEmpty) {
        _showMsg('يرجى إدخال الاسم الكامل.');
        return;
      }
      if (phone.isEmpty || phone.replaceAll(RegExp(r'[^\d]'), '').length < 7) {
        _showMsg('يرجى إدخال رقم جوال صحيح (إجباري لمزامنة جهات الاتصال).');
        return;
      }
    }

    setState(() => _isLoading = true);
    try {
      final AuthResult result = _isLoginMode
          ? await _authService.signIn(
              email: email,
              password: password,
              isArabic: true,
            )
          : await _authService.signUp(
              name: name,
              phone: phone,
              countryCode: _selectedCountryCode,
              email: email,
              password: password,
              isArabic: true,
            );

      if (!result.success) {
        _showMsg(result.message ?? 'تعذر إتمام العملية.');
      } else if (result.needsVerification) {
        _showMsg(
          'تم إنشاء الحساب بنجاح. يرجى تفعيل بريدك الإلكتروني من الرابط المرسل.',
          isError: false,
        );
        setState(() => _isLoginMode = true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    try {
      final result = await _authService.signInWithGoogle(isArabic: true);
      if (!result.success) {
        _showMsg(result.message ?? 'تعذر تسجيل الدخول بحساب جوجل.');
      } else if (result.needsPhoneNumber && mounted) {
        await AuthDialogs.showMandatoryPhoneDialog(
          context: context,
          onMessage: _showMsg,
        );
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
                    const PublicHubTopBar(),
                    const SizedBox(height: 20),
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
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.account_balance_rounded,
                          color: Color(0xFF0A0A0C),
                          size: 38,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'صلالة للمحاسبة والشات',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'منظومة مالية دولية (IFRS / IAS) وتواصل فوري للأعمال',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFFD4AF37),
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFF141820),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFD4AF37).withOpacity(0.28),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _isLoginMode ? 'تسجيل الدخول' : 'إنشاء حساب جديد',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (!_isLoginMode) ...[
                            _buildField(
                              controller: _nameCtrl,
                              label: 'الاسم الكامل',
                              icon: Icons.person_outline,
                            ),
                            const SizedBox(height: 12),
                            _buildCountrySelector(),
                            const SizedBox(height: 12),
                            _buildField(
                              controller: _phoneCtrl,
                              label: 'رقم الجوال (إجباري)',
                              icon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                            ),
                            const SizedBox(height: 12),
                          ],
                          _buildField(
                            controller: _emailCtrl,
                            label: 'البريد الإلكتروني',
                            icon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passwordCtrl,
                            obscureText: _obscurePassword,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              labelText: 'كلمة المرور',
                              labelStyle:
                                  const TextStyle(color: Colors.white70),
                              prefixIcon: const Icon(
                                Icons.lock_outline,
                                color: Color(0xFFD4AF37),
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: Colors.white54,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                              filled: true,
                              fillColor: const Color(0xFF0E1218),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    const BorderSide(color: Colors.white12),
                              ),
                            ),
                          ),
                          if (_isLoginMode) ...[
                            const SizedBox(height: 4),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: _isLoading
                                    ? null
                                    : () =>
                                        AuthDialogs.showForgotPasswordDialog(
                                          context: context,
                                          initialEmail: _emailCtrl.text,
                                          onMessage: _showMsg,
                                        ),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                ),
                                child: const Text(
                                  'نسيت كلمة المرور؟',
                                  style: TextStyle(
                                    color: Color(0xFFD4AF37),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ),
                          ] else
                            const SizedBox(height: 18),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: _isLoading ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFD4AF37),
                              foregroundColor: const Color(0xFF0A0A0C),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Color(0xFF0A0A0C),
                                    ),
                                  )
                                : Text(
                                    _isLoginMode
                                        ? 'تسجيل الدخول'
                                        : 'إنشاء حساب',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: _isLoading
                                ? null
                                : () {
                                    setState(
                                      () => _isLoginMode = !_isLoginMode,
                                    );
                                  },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFD4AF37),
                              side: const BorderSide(
                                color: Color(0xFFD4AF37),
                                width: 1.2,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              _isLoginMode ? 'إنشاء حساب' : 'تسجيل الدخول',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Row(
                            children: [
                              Expanded(child: Divider(color: Colors.white12)),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  'أو',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              Expanded(child: Divider(color: Colors.white12)),
                            ],
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: _isLoading ? null : _handleGoogleSignIn,
                            icon: const Icon(
                              Icons.g_mobiledata_rounded,
                              size: 28,
                              color: Colors.white,
                            ),
                            label: const Text(
                              'تسجيل الدخول بحساب جوجل',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: const Color(0xFF1C222D),
                              side: const BorderSide(color: Colors.white24),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCountrySelector() {
    return InkWell(
      onTap: () {
        PhoneUtils.openCountryPicker(
          context: context,
          onSelected: (code, flag) {
            setState(() {
              _selectedCountryCode = code;
              _selectedCountryFlag = flag;
            });
          },
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1218),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            Text(_selectedCountryFlag, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Text(
              _selectedCountryCode,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            const Text(
              'اختر الدولة',
              style: TextStyle(color: Color(0xFFD4AF37), fontSize: 12.5),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down,
              color: Color(0xFFD4AF37),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: Icon(icon, color: const Color(0xFFD4AF37)),
        filled: true,
        fillColor: const Color(0xFF0E1218),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white12),
        ),
      ),
    );
  }
}
