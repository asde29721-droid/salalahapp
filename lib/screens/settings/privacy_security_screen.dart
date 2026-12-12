import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/privacy_settings_model.dart';
import '../../services/privacy_service.dart';
import 'blocked_users_screen.dart';

class PrivacySecurityScreen extends StatelessWidget {
  const PrivacySecurityScreen({super.key});

  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141418);
  static const Color _gold = Color(0xFFD4AF37);

  Future<void> _pickAudience({
    required BuildContext context,
    required String title,
    required PrivacyAudience currentValue,
    required Future<void> Function(PrivacyAudience selected) onSelected,
  }) async {
    final picked = await showModalBottomSheet<PrivacyAudience>(
      context: context,
      backgroundColor: _cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    title,
                    style: GoogleFonts.cairo(
                      color: _gold,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                ...PrivacyAudience.values.map((option) {
                  return RadioListTile<PrivacyAudience>(
                    activeColor: _gold,
                    value: option,
                    groupValue: currentValue,
                    title: Text(
                      PrivacySettingsModel.audienceLabel(option),
                      style: GoogleFonts.cairo(color: Colors.white),
                    ),
                    onChanged: (val) => Navigator.of(ctx).pop(val),
                  );
                }),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );

    if (picked != null && picked != currentValue) {
      await onSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = PrivacyService();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _cardDark,
          foregroundColor: _gold,
          title: Text(
            'الخصوصية والأمان',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
        ),
        body: StreamBuilder<PrivacySettingsModel>(
          stream: service.watchMyPrivacy(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: _gold),
              );
            }

            final settings = snapshot.data ?? const PrivacySettingsModel();

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _sectionTitle('من يمكنه رؤية معلوماتي الشخصية'),
                _cardWrapper(
                  Column(
                    children: [
                      _audienceTile(
                        context: context,
                        icon: Icons.access_time,
                        title: 'آخر ظهور ومتصل الآن',
                        value: settings.lastSeen,
                        onTap: () => _pickAudience(
                          context: context,
                          title: 'من يمكنه رؤية آخر ظهور؟',
                          currentValue: settings.lastSeen,
                          onSelected: (val) => service.savePrivacySettings(
                            settings.copyWith(lastSeen: val),
                          ),
                        ),
                      ),
                      const Divider(color: Colors.white10, height: 1),
                      _audienceTile(
                        context: context,
                        icon: Icons.account_circle_outlined,
                        title: 'الصورة الشخصية',
                        value: settings.profilePhoto,
                        onTap: () => _pickAudience(
                          context: context,
                          title: 'من يمكنه رؤية صورتك الشخصية؟',
                          currentValue: settings.profilePhoto,
                          onSelected: (val) => service.savePrivacySettings(
                            settings.copyWith(profilePhoto: val),
                          ),
                        ),
                      ),
                      const Divider(color: Colors.white10, height: 1),
                      _audienceTile(
                        context: context,
                        icon: Icons.info_outline,
                        title: 'النبذة التعريفية',
                        value: settings.about,
                        onTap: () => _pickAudience(
                          context: context,
                          title: 'من يمكنه رؤية النبذة؟',
                          currentValue: settings.about,
                          onSelected: (val) => service.savePrivacySettings(
                            settings.copyWith(about: val),
                          ),
                        ),
                      ),
                      const Divider(color: Colors.white10, height: 1),
                      _audienceTile(
                        context: context,
                        icon: Icons.group_add_outlined,
                        title: 'المجموعات',
                        value: settings.groupAdd,
                        onTap: () => _pickAudience(
                          context: context,
                          title: 'من يمكنه إضافتك إلى المجموعات؟',
                          currentValue: settings.groupAdd,
                          onSelected: (val) => service.savePrivacySettings(
                            settings.copyWith(groupAdd: val),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _sectionTitle('المراسلة والحماية'),
                _cardWrapper(
                  Column(
                    children: [
                      SwitchListTile(
                        activeColor: _gold,
                        secondary: const Icon(
                          Icons.done_all,
                          color: _gold,
                        ),
                        title: Text(
                          'مؤشرات قراءة الرسائل',
                          style: GoogleFonts.cairo(color: Colors.white),
                        ),
                        subtitle: Text(
                          'إظهار أو إخفاء علامة القراءة في المحادثات الفردية',
                          style: GoogleFonts.cairo(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                        value: settings.readReceipts,
                        onChanged: (val) => service.savePrivacySettings(
                          settings.copyWith(readReceipts: val),
                        ),
                      ),
                      const Divider(color: Colors.white10, height: 1),
                      SwitchListTile(
                        activeColor: _gold,
                        secondary: const Icon(
                          Icons.lock_outline,
                          color: _gold,
                        ),
                        title: Text(
                          'قفل التطبيق عند الفتح',
                          style: GoogleFonts.cairo(color: Colors.white),
                        ),
                        subtitle: Text(
                          'حماية إضافية للخصوصية وفق معايير OWASP',
                          style: GoogleFonts.cairo(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                        value: settings.appLockEnabled,
                        onChanged: (val) => service.savePrivacySettings(
                          settings.copyWith(appLockEnabled: val),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _sectionTitle('إدارة الحظر'),
                _cardWrapper(
                  ListTile(
                    leading: const Icon(Icons.block, color: Colors.redAccent),
                    title: Text(
                      'جهات الاتصال المحظورة',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      '${settings.blockedUsers.length} مستخدم محظور',
                      style: GoogleFonts.cairo(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios,
                      color: _gold,
                      size: 16,
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const BlockedUsersScreen(),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, right: 4),
      child: Text(
        text,
        style: GoogleFonts.cairo(
          color: _gold,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _cardWrapper(Widget child) {
    return Container(
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _gold.withOpacity(0.22)),
      ),
      child: child,
    );
  }

  Widget _audienceTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required PrivacyAudience value,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: _gold),
      title: Text(title, style: GoogleFonts.cairo(color: Colors.white)),
      subtitle: Text(
        PrivacySettingsModel.audienceLabel(value),
        style: GoogleFonts.cairo(color: _gold, fontSize: 12.5),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        color: Colors.white38,
        size: 15,
      ),
      onTap: onTap,
    );
  }
}
