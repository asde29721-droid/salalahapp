import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'accounting/accounting_home_screen.dart';
import 'chat/salalah_chat_screen.dart';
import 'settings/privacy_security_screen.dart';

// ==========================================
// 2. الشاشة الرئيسية (البوابة المعمارية)
// ==========================================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color _goldAccent = Color(0xFFD4AF37);
  static const Color _chatAccent = Color(0xFF25D366);
  static const Color _dialogSurface = Color(0xFF141418);
  static const String _developerUsername = 'admin';
  static const String _developerPasscode = '7777777777';

  int _tapCount = 0;
  DateTime? _lastTapTime;

  String _resolveCurrentUserId() {
    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid.trim() ?? '';
    return uid.isNotEmpty ? uid : 'guest_user';
  }

  String _resolveCurrentUserName() {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName?.trim() ?? '';
    if (displayName.isNotEmpty) return displayName;

    final email = user?.email?.trim() ?? '';
    if (email.isNotEmpty && email.contains('@')) {
      return email.split('@').first;
    }
    return 'مستخدم صلالة';
  }

  void _handleSecretTap() {
    final now = DateTime.now();
    if (_lastTapTime == null ||
        now.difference(_lastTapTime!) > const Duration(seconds: 1)) {
      _tapCount = 1;
    } else {
      _tapCount++;
    }
    _lastTapTime = now;

    if (_tapCount >= 5) {
      _tapCount = 0;
      _showDeveloperLoginDialog();
    }
  }

  void _openSalalahChat() {
    final currentUserId = _resolveCurrentUserId();
    final currentUserName = _resolveCurrentUserName();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SalalahChatScreen(
          currentUserId: currentUserId,
          currentUserName: currentUserName,
        ),
      ),
    );
  }

  void _openAccountingModule() {
    final currentUserId = _resolveCurrentUserId();
    final currentUserName = _resolveCurrentUserName();
    final companyId =
        currentUserId != 'guest_user' ? currentUserId : 'salalah_default_co';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AccountingHomeScreen(
          companyId: companyId,
          actorId: currentUserId,
          actorName: currentUserName,
        ),
      ),
    );
  }

  void _openPrivacySecurity() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PrivacySecurityScreen(),
      ),
    );
  }

  Future<void> _signOutCurrentSession() async {
    await FirebaseAuth.instance.signOut();
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
  }

  void _showDeveloperLoginDialog() {
    final userController = TextEditingController();
    final passController = TextEditingController();
    String? errorMessage;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: _dialogSurface,
          shape: RoundedRectangleBorder(
            side: const BorderSide(color: _goldAccent, width: 1.5),
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'دخول المطورين',
            style: TextStyle(color: _goldAccent, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: userController,
                textInputAction: TextInputAction.next,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'اسم المستخدم',
                  labelStyle: TextStyle(color: Colors.white70),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: passController,
                obscureText: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور',
                  labelStyle: TextStyle(color: Colors.white70),
                ),
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  errorMessage!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12.5),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                userController.dispose();
                passController.dispose();
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'إلغاء',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _goldAccent,
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                final enteredUser = userController.text.trim();
                final enteredPass = passController.text.trim();

                if (enteredUser == _developerUsername &&
                    enteredPass == _developerPasscode) {
                  userController.dispose();
                  passController.dispose();
                  Navigator.pop(dialogContext);
                  if (mounted) {
                    _openAccountingModule();
                  }
                } else {
                  setDialogState(() {
                    errorMessage = 'بيانات الدخول غير صحيحة.';
                  });
                }
              },
              child: const Text('دخول'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'الخصوصية والأمان',
            icon: const Icon(Icons.security, color: _goldAccent),
            onPressed: _openPrivacySecurity,
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout, color: Colors.white54),
            onPressed: _signOutCurrentSession,
          ),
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
                    Text(
                      'صلالة للمحاسبة والشات',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: _goldAccent,
                      ),
                    ),
                    SizedBox(height: 20),
                    Icon(
                      Icons.diamond_outlined,
                      size: 80,
                      color: _goldAccent,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 50),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildPortalActionButton(
                    label: 'صلالة شات',
                    borderColor: _chatAccent,
                    textColor: _chatAccent,
                    onTap: _openSalalahChat,
                  ),
                  _buildPortalActionButton(
                    label: 'صلالة للمحاسبة',
                    borderColor: _goldAccent,
                    textColor: _goldAccent,
                    onTap: _handleSecretTap,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortalActionButton({
    required String label,
    required Color borderColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          border: Border.all(color: borderColor, width: 1.5),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
    );
  }
}
