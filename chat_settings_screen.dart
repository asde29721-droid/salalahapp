import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/theme/salalah_theme.dart';

class ChatSettingsScreen extends StatelessWidget {
  const ChatSettingsScreen({super.key});

  void _showSoon(BuildContext context, String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title — جاهز للتخصيص في المرحلة القادمة')),
    );
  }

  Widget _item({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.white70),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: Colors.white54, fontSize: 12.5),
      ),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final name = (user?.displayName ?? '').trim().isNotEmpty
        ? user!.displayName!.trim()
        : ((user?.email ?? '').contains('@')
            ? user!.email!.split('@').first
            : 'مستخدم صلالة');
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: SalalahTheme.bgDark,
        appBar: AppBar(
          backgroundColor: SalalahTheme.surfaceDark,
          title: const Text(
            'الإعدادات',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        body: ListView(
          children: [
            ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                radius: 28,
                backgroundColor: SalalahTheme.waGreenBright,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                user?.email ?? 'متصل الآن',
                style: const TextStyle(color: Colors.white60, fontSize: 13),
              ),
            ),
            const Divider(color: Colors.white12, height: 1),
            _item(
              context: context,
              icon: Icons.key_rounded,
              title: 'الحساب',
              subtitle: 'إشعارات الأمان، التحقق بخطوتين',
              onTap: () => _showSoon(context, 'الحساب'),
            ),
            _item(
              context: context,
              icon: Icons.lock_outline_rounded,
              title: 'الخصوصية',
              subtitle: 'جهات الاتصال المحظورة، آخر ظهور',
              onTap: () => _showSoon(context, 'الخصوصية'),
            ),
            _item(
              context: context,
              icon: Icons.chat_outlined,
              title: 'الدردشات',
              subtitle: 'المظهر، الخلفية، سجل الدردشات',
              onTap: () => _showSoon(context, 'الدردشات'),
            ),
            _item(
              context: context,
              icon: Icons.notifications_none_rounded,
              title: 'الإشعارات',
              subtitle: 'نغمات الرسائل والمجموعات والمكالمات',
              onTap: () => _showSoon(context, 'الإشعارات'),
            ),
            _item(
              context: context,
              icon: Icons.data_usage_rounded,
              title: 'التخزين والبيانات',
              subtitle: 'استخدام الشبكة، التنزيل التلقائي',
              onTap: () => _showSoon(context, 'التخزين والبيانات'),
            ),
            _item(
              context: context,
              icon: Icons.help_outline_rounded,
              title: 'المساعدة',
              subtitle: 'مركز المساعدة، اتصل بنا، سياسة الخصوصية',
              onTap: () => _showSoon(context, 'المساعدة'),
            ),
          ],
        ),
      ),
    );
  }
}
