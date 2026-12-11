import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';

class ChatGateBanner extends StatelessWidget {
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  final bool isEnabled;
  final ValueChanged<bool> onToggle;
  final VoidCallback onOpenChat;

  const ChatGateBanner({
    super.key,
    required this.isEnabled,
    required this.onToggle,
    required this.onOpenChat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isEnabled
              ? const Color.fromRGBO(212, 175, 55, 0.55)
              : Colors.white12,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isEnabled
                ? Icons.chat_bubble_outline_rounded
                : Icons.battery_saver_rounded,
            color: isEnabled ? _gold : const Color(0xFF4ADE80),
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEnabled
                      ? 'بوابة الشات: مفتوحة'
                      : 'بوابة الشات: مغلقة (توفير البطارية)',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  isEnabled
                      ? 'يمكنك الدخول إلى صلالة شات الآن'
                      : 'محرك الدردشة مجمّد تماماً لأعلى سرعة وخفة',
                  style: GoogleFonts.cairo(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          if (isEnabled)
            TextButton(
              onPressed: onOpenChat,
              style: TextButton.styleFrom(
                backgroundColor: const Color.fromRGBO(212, 175, 55, 0.16),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                'دخول',
                style: GoogleFonts.cairo(
                  color: _gold,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          Switch(
            value: isEnabled,
            activeColor: _gold,
            onChanged: onToggle,
          ),
        ],
      ),
    );
  }
}

class QuickCurrencySwitcher extends StatelessWidget {
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  final AppCurrency selectedCurrency;
  final ValueChanged<AppCurrency> onSelected;

  const QuickCurrencySwitcher({
    super.key,
    required this.selectedCurrency,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Text(
            'عملة العرض:',
            style: GoogleFonts.cairo(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: AppCurrency.primaryCurrencies.map((currency) {
                  final selected = selectedCurrency == currency;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      selected: selected,
                      label: Text('${currency.arabicName} (${currency.code})'),
                      selectedColor: _gold,
                      backgroundColor: _bgDark,
                      labelStyle: GoogleFonts.cairo(
                        color: selected ? Colors.black : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                      ),
                      onSelected: (_) => onSelected(currency),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GovernanceBanner extends StatelessWidget {
  static const Color _cardDark = Color(0xFF141419);

  final bool isBalanced;
  final bool isPeriodLocked;

  const GovernanceBanner({
    super.key,
    required this.isBalanced,
    required this.isPeriodLocked,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isBalanced
              ? const Color.fromRGBO(74, 222, 128, 0.45)
              : const Color.fromRGBO(248, 113, 113, 0.6),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isBalanced
                ? Icons.verified_user_outlined
                : Icons.warning_amber_rounded,
            color: isBalanced
                ? const Color(0xFF4ADE80)
                : const Color(0xFFF87171),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isBalanced
                  ? 'الميزان متوازن والدفاتر منضبطة • حالة الفترة الحالية: ${isPeriodLocked ? "مقفلة" : "مفتوحة"}.'
                  : 'تنبيه: يوجد فرق في ميزان المراجعة يتطلب مراجعة القيود • الفترة: ${isPeriodLocked ? "مقفلة" : "مفتوحة"}.',
              style: GoogleFonts.cairo(color: Colors.white, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class AccountingKpiGrid extends StatelessWidget {
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  final FinancialSnapshot snapshot;
  final String Function(double) formatAmount;

  const AccountingKpiGrid({
    super.key,
    required this.snapshot,
    required this.formatAmount,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.55,
      children: [
        _kpiTile(
          title: 'إجمالي الأصول',
          value: formatAmount(snapshot.totalAssetsYer),
          color: const Color(0xFF38BDF8),
        ),
        _kpiTile(
          title: 'إجمالي الالتزامات',
          value: formatAmount(snapshot.totalLiabilitiesYer),
          color: const Color(0xFFFBBF24),
        ),
        _kpiTile(
          title: 'حقوق الملكية',
          value: formatAmount(snapshot.totalEquityYer),
          color: _gold,
        ),
        _kpiTile(
          title: 'صافي الدخل',
          value: formatAmount(snapshot.netIncomeYer),
          color: snapshot.netIncomeYer >= 0
              ? const Color(0xFF4ADE80)
              : const Color(0xFFF87171),
        ),
      ],
    );
  }

  Widget _kpiTile({
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: GoogleFonts.cairo(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: GoogleFonts.cairo(
                color: color,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AccountingModuleCard extends StatelessWidget {
  static const Color _cardDark = Color(0xFF141419);

  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const AccountingModuleCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: accent.withAlpha(38),
          child: Icon(icon, color: accent),
        ),
        title: Text(
          title,
          style: GoogleFonts.cairo(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            style: GoogleFonts.cairo(color: Colors.white70, fontSize: 11.5),
          ),
        ),
        trailing: Text(
          badge,
          style: GoogleFonts.cairo(
            color: accent,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
