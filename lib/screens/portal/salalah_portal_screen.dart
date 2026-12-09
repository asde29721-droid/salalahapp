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
      String msg = 'تعذر إتمام العملية: ${e.message}';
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
      _showMsg('حدث خطأ غير متوقع: $e');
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
                            _buildField(
                              controller: _phoneCtrl,
                              label: 'رقم الجوال',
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
                          const SizedBox(height: 20),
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
                                    _isLoginMode ? 'دخول آمن' : 'إنشاء الحساب',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () {
                              setState(() => _isLoginMode = !_isLoginMode);
                            },
                            child: Text(
                              _isLoginMode
                                  ? 'ليس لديك حساب؟ أنشئ حساباً جديداً'
                                  : 'لديك حساب بالفعل؟ سجّل الدخول',
                              style: const TextStyle(
                                color: Color(0xFFD4AF37),
                                fontSize: 13,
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

class SalalahPortalScreen extends StatelessWidget {
  final User user;
  final List<AccountNode> defaultAccounts;
  final Map<AppCurrency, double> defaultRatesToYer;

  const SalalahPortalScreen({
    super.key,
    required this.user,
    required this.defaultAccounts,
    required this.defaultRatesToYer,
  });

  String get _displayName {
    final name = (user.displayName ?? '').trim();
    if (name.isNotEmpty) return name;
    final email = (user.email ?? '').trim();
    if (email.contains('@')) return email.split('@').first;
    return 'أبو سالم';
  }

  void _openAccounting(BuildContext context) {
    final accountingService = AccountingService();
    final firestoreService = FirestoreAccountingService(
      engine: accountingService,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AccountingHomeScreen(
          companyId: 'salalah-hub-main',
          companyName: 'صلالة للمحاسبة',
          accountingService: accountingService,
          firestoreService: firestoreService,
          initialAccounts: defaultAccounts,
          initialExchangeRatesToYer: defaultRatesToYer,
          currentRole: UserRole.owner,
          actorName: _displayName,
          actorId: user.uid,
        ),
      ),
    );
  }

  void _openChat(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SalalahChatScreen(
          currentUserId: user.uid,
          currentUserName: _displayName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A0C),
        appBar: AppBar(
          backgroundColor: const Color(0xFF141820),
          foregroundColor: Colors.white,
          title: const Text(
            'صلالة للمحاسبة والشات',
            style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: 'تسجيل الخروج',
              onPressed: () => FirebaseAuth.instance.signOut(),
              icon: const Icon(Icons.logout_rounded, color: Color(0xFFD4AF37)),
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF181D27), Color(0xFF10131A)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFD4AF37).withOpacity(0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'مرحباً، $_displayName',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        user.email ?? '',
                        style: const TextStyle(
                          color: Color(0xFFD4AF37),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'اختر البوابة التي ترغب بالدخول إليها الآن:',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildPortalCard(
                          title: 'صلالة للمحاسبة',
                          subtitle: 'النظام المحاسبي الدولي\nIFRS / IAS',
                          icon: Icons.account_balance_wallet_rounded,
                          accent: const Color(0xFFD4AF37),
                          onTap: () => _openAccounting(context),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _buildPortalCard(
                          title: 'صلالة شات',
                          subtitle: 'التواصل الفوري\nوالمحادثات المباشرة',
                          icon: Icons.chat_rounded,
                          accent: const Color(0xFF00A884),
                          onTap: () => _openChat(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'صلالة • معايير دولية وأمان سحابي متكامل',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white38, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPortalCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF141820),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent.withOpacity(0.55), width: 1.3),
          boxShadow: [
            BoxShadow(
              color: accent.withOpacity(0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 34,
              backgroundColor: accent.withOpacity(0.16),
              child: Icon(icon, color: accent, size: 34),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// END_OF_FILE
