import 'package:flutter/material.dart';
import 'portal_visual_components.dart';

/// أقسام المحتوى الرئيسية في البوابة (البوابات، الخدمات الإيمانية، والخدمات الإضافية)
class PortalSectionsView extends StatelessWidget {
  final ScrollController scrollController;
  final bool isOpeningAccounting;
  final VoidCallback onOpenChat;
  final VoidCallback onOpenAccounting;
  final VoidCallback onOpenQuran;
  final VoidCallback onOpenAdhkar;
  final VoidCallback onOpenSermons;
  final VoidCallback onOpenWorldRadio;
  final VoidCallback onOpenExchangeRates;
  final VoidCallback onOpenWorldClock;
  final VoidCallback onAddServiceTap;

  const PortalSectionsView({
    super.key,
    required this.scrollController,
    required this.isOpeningAccounting,
    required this.onOpenChat,
    required this.onOpenAccounting,
    required this.onOpenQuran,
    required this.onOpenAdhkar,
    required this.onOpenSermons,
    required this.onOpenWorldRadio,
    required this.onOpenExchangeRates,
    required this.onOpenWorldClock,
    required this.onAddServiceTap,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PortalSectionHeader(title: 'البوابات الرئيسية'),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // يمين: صلالة للشات
                Expanded(
                  child: PortalGatewayCard(
                    title: 'صلالة للشات',
                    subtitle: 'التواصل الفوري والأعمال',
                    buttonLabel: 'دخول بوابة الشات',
                    icon: Icons.chat_bubble_rounded,
                    iconColor: PortalColors.emeraldAccent,
                    glowColor: PortalColors.emeraldAccent,
                    patternColor: const Color(0x1F25D366),
                    gradientColors: const [
                      PortalColors.emeraldCardStart,
                      PortalColors.emeraldCardEnd,
                    ],
                    onTap: onOpenChat,
                  ),
                ),
                const SizedBox(width: 12),
                // يسار: صلالة للمحاسبة
                Expanded(
                  child: PortalGatewayCard(
                    title: 'صلالة للمحاسبة',
                    subtitle: 'المنظومة المالية الدولية (IFRS)',
                    buttonLabel: 'دخول بوابة المحاسبة',
                    icon: Icons.account_balance_rounded,
                    iconColor: PortalColors.goldLight,
                    glowColor: PortalColors.gold,
                    patternColor: const Color(0x22D4AF37),
                    gradientColors: const [
                      PortalColors.goldCardStart,
                      PortalColors.goldCardEnd,
                    ],
                    isLoading: isOpeningAccounting,
                    onTap: onOpenAccounting,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const PortalSectionHeader(title: 'الخدمات الثقافية والإيمانية'),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: PortalServiceTile(
                    title: 'قنوات القرآن',
                    subtitle: '20 إذاعة بث مباشر للقرآن الكريم',
                    icon: Icons.menu_book_rounded,
                    actionLabel: 'استماع',
                    onTap: onOpenQuran,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PortalServiceTile(
                    title: 'الأدعية والأذكار',
                    subtitle: 'الأذكار اليومية والأدعية المأثورة',
                    icon: Icons.volunteer_activism_rounded,
                    onTap: onOpenAdhkar,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: PortalServiceTile(
                    title: 'المواعظ والأحاديث',
                    subtitle: '20 قناة للدروس والخطب النافعة',
                    icon: Icons.mosque_rounded,
                    onTap: onOpenSermons,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PortalServiceTile(
                    title: 'راديو العالم',
                    subtitle: '20 إذاعة عربية وعالمية مباشرة',
                    icon: Icons.radio_rounded,
                    actionLabel: 'استماع',
                    onTap: onOpenWorldRadio,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const PortalSectionHeader(title: 'خدمات إضافية'),
          const SizedBox(height: 12),
          Row(
            children: [
              PortalExtraTile(
                title: 'أسعار الصرف',
                subtitle: 'العملات العالمية',
                icon: Icons.currency_exchange_rounded,
                onTap: onOpenExchangeRates,
              ),
              const SizedBox(width: 10),
              PortalExtraTile(
                title: 'توقيت العالم',
                subtitle: 'الساعة العالمية',
                icon: Icons.public_rounded,
                onTap: onOpenWorldClock,
              ),
              const SizedBox(width: 10),
              PortalExtraTile(
                title: 'إضافة خدمة +',
                subtitle: 'قريباً',
                icon: Icons.add_circle_outline_rounded,
                isPlaceholder: true,
                onTap: onAddServiceTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
