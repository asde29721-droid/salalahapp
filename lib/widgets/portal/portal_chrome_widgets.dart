import 'package:flutter/material.dart';
import 'portal_visual_components.dart';

/// الشريط العلوي لواجهة البوابات (الشعار، اسم التطبيق، الترحيب، والإعدادات)
class PortalTopHeader extends StatelessWidget {
  final String displayName;
  final VoidCallback onSettingsTap;

  const PortalTopHeader({
    super.key,
    required this.displayName,
    required this.onSettingsTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: PortalColors.headerBg,
        border: Border(
          bottom: BorderSide(
            color: PortalColors.gold.withOpacity(0.22),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF2B2210), Color(0xFF120F0A)],
              ),
              border: Border.all(color: PortalColors.gold, width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: PortalColors.gold.withOpacity(0.24),
                  blurRadius: 10,
                ),
              ],
            ),
            child: const Center(
              child: Text(
                'صلالة',
                style: TextStyle(
                  color: PortalColors.goldLight,
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'صلالة للمحاسبة والشات',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'منظومة الأعمال والتواصل الشامل',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white60, fontSize: 10.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'أهلاً بك،',
                style: TextStyle(color: Colors.white60, fontSize: 10),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: PortalColors.emeraldAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 92),
                    child: Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: PortalColors.goldLight,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onSettingsTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: PortalColors.cardDark,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: PortalColors.gold.withOpacity(0.32)),
              ),
              child: const Icon(
                Icons.settings_outlined,
                color: PortalColors.goldLight,
                size: 19,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// الشريط السفلي للتنقل السريع بين البوابات والأقسام
class PortalBottomNavBar extends StatelessWidget {
  final ValueChanged<int> onTap;

  const PortalBottomNavBar({super.key, required this.onTap});

  static const _items = [
    (icon: Icons.grid_view_rounded, label: 'البوابات'),
    (icon: Icons.chat_bubble_outline_rounded, label: 'المحادثات'),
    (icon: Icons.account_balance_wallet_outlined, label: 'المالية'),
    (icon: Icons.widgets_outlined, label: 'الخدمات'),
    (icon: Icons.person_outline_rounded, label: 'الملف الشخصي'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: PortalColors.headerBg,
        border: Border(
          top: BorderSide(
            color: PortalColors.gold.withOpacity(0.24),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(_items.length, (i) {
            final bool active = i == 0;
            final item = _items[i];
            return Expanded(
              child: InkWell(
                onTap: () => onTap(i),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 2.2,
                      width: 34,
                      decoration: BoxDecoration(
                        color: active ? PortalColors.gold : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Icon(
                      item.icon,
                      size: 21,
                      color: active ? PortalColors.goldLight : Colors.white54,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight:
                            active ? FontWeight.bold : FontWeight.normal,
                        color: active ? PortalColors.goldLight : Colors.white54,
                      ),
                    ),
                    const SizedBox(height: 7),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// نافذة بيانات الحساب وتسجيل الخروج
void showPortalProfileSheet({
  required BuildContext context,
  required String displayName,
  required String email,
  required Future<void> Function() onSignOut,
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: PortalColors.cardDark,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetContext) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: PortalColors.gold.withOpacity(0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              CircleAvatar(
                radius: 30,
                backgroundColor: PortalColors.gold.withOpacity(0.16),
                child: const Icon(
                  Icons.person_rounded,
                  color: PortalColors.goldLight,
                  size: 32,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                displayName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (email.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  email,
                  style: const TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    await onSignOut();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent.withOpacity(0.16),
                    foregroundColor: Colors.redAccent,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: Colors.redAccent.withOpacity(0.5),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text(
                    'تسجيل الخروج',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
