import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';

class TrialBalanceCard extends StatelessWidget {
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  final FinancialSnapshot snapshot;
  final String Function(double yerAmount) formatAmount;
  final String Function(AccountType type) accountTypeLabel;

  const TrialBalanceCard({
    super.key,
    required this.snapshot,
    required this.formatAmount,
    required this.accountTypeLabel,
  });

  @override
  Widget build(BuildContext context) {
    final postingRows = snapshot.accountBalances
        .where((row) => row.account.allowsDirectPosting)
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'ميزان المراجعة (Trial Balance)',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${postingRows.length} حساب',
                  style: GoogleFonts.cairo(
                    color: _gold,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white12),
          if (postingRows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'لا توجد حسابات قابلة للترحيل المباشر لعرضها.',
                  style: GoogleFonts.cairo(color: Colors.white70),
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 18,
                horizontalMargin: 14,
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFF1C1C24),
                ),
                columns: [
                  DataColumn(
                    label: Text('الرمز', style: GoogleFonts.cairo(color: _gold)),
                  ),
                  DataColumn(
                    label: Text('الحساب', style: GoogleFonts.cairo(color: _gold)),
                  ),
                  DataColumn(
                    label: Text('النوع', style: GoogleFonts.cairo(color: _gold)),
                  ),
                  DataColumn(
                    numeric: true,
                    label: Text('مدين', style: GoogleFonts.cairo(color: _gold)),
                  ),
                  DataColumn(
                    numeric: true,
                    label: Text('دائن', style: GoogleFonts.cairo(color: _gold)),
                  ),
                  DataColumn(
                    numeric: true,
                    label: Text(
                      'الرصيد الصافي',
                      style: GoogleFonts.cairo(color: _gold),
                    ),
                  ),
                ],
                rows: postingRows.map((row) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          row.account.code,
                          style: GoogleFonts.cairo(color: Colors.white70),
                        ),
                      ),
                      DataCell(
                        Text(
                          row.account.name,
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          accountTypeLabel(row.account.type),
                          style: GoogleFonts.cairo(color: Colors.white70),
                        ),
                      ),
                      DataCell(
                        Text(
                          formatAmount(row.debitTotalYer),
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          formatAmount(row.creditTotalYer),
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          formatAmount(row.netBalanceYer),
                          style: GoogleFonts.cairo(
                            color: _gold,
                            fontWeight: FontWeight.bold,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          const Divider(height: 1, color: Colors.white12),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              children: [
                _metricChip(
                  label: 'إجمالي المدين',
                  value: formatAmount(snapshot.trialBalanceDebitYer),
                  accent: const Color(0xFF38BDF8),
                ),
                _metricChip(
                  label: 'إجمالي الدائن',
                  value: formatAmount(snapshot.trialBalanceCreditYer),
                  accent: const Color(0xFF4ADE80),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricChip({
    required String label,
    required String value,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _bgDark,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withAlpha(115)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.cairo(color: Colors.white70, fontSize: 11.5),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: GoogleFonts.cairo(
              color: accent,
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class IncomeStatementCard extends StatelessWidget {
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  final FinancialSnapshot snapshot;
  final String Function(double yerAmount) formatAmount;

  const IncomeStatementCard({
    super.key,
    required this.snapshot,
    required this.formatAmount,
  });

  @override
  Widget build(BuildContext context) {
    final isProfit = snapshot.netIncomeYer >= 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'قائمة الدخل (الأرباح والخسائر)',
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontSize: 15.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          _StatementRow(
            title: 'إجمالي الإيرادات',
            value: formatAmount(snapshot.totalRevenueYer),
            valueColor: const Color(0xFF4ADE80),
          ),
          const SizedBox(height: 10),
          _StatementRow(
            title: 'إجمالي المصروفات',
            value: formatAmount(snapshot.totalExpensesYer),
            valueColor: const Color(0xFFF87171),
          ),
          const Divider(height: 24, color: Colors.white24),
          _StatementRow(
            title: isProfit ? 'صافي الربح للفترة' : 'صافي الخسارة للفترة',
            value: formatAmount(snapshot.netIncomeYer),
            valueColor: isProfit ? _gold : const Color(0xFFF87171),
            isBold: true,
          ),
        ],
      ),
    );
  }
}

class BalanceSheetCard extends StatelessWidget {
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  final FinancialSnapshot snapshot;
  final String Function(double yerAmount) formatAmount;

  const BalanceSheetCard({
    super.key,
    required this.snapshot,
    required this.formatAmount,
  });

  @override
  Widget build(BuildContext context) {
    final totalLiabilitiesAndEquity =
        snapshot.totalLiabilitiesYer + snapshot.totalEquityYer;
    final diff = (snapshot.totalAssetsYer - totalLiabilitiesAndEquity).abs();
    final isBalanced = diff < 0.01;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'قائمة المركز المالي (الميزانية العمومية)',
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontSize: 15.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          _StatementRow(
            title: 'إجمالي الأصول',
            value: formatAmount(snapshot.totalAssetsYer),
            valueColor: const Color(0xFF38BDF8),
            isBold: true,
          ),
          const Divider(height: 22, color: Colors.white12),
          _StatementRow(
            title: 'إجمالي الالتزامات',
            value: formatAmount(snapshot.totalLiabilitiesYer),
            valueColor: const Color(0xFFF87171),
          ),
          const SizedBox(height: 10),
          _StatementRow(
            title: 'إجمالي حقوق الملكية (شاملاً صافي الربح/الخسارة)',
            value: formatAmount(snapshot.totalEquityYer),
            valueColor: const Color(0xFF4ADE80),
          ),
          const Divider(height: 22, color: Colors.white24),
          _StatementRow(
            title: 'إجمالي الالتزامات وحقوق الملكية',
            value: formatAmount(totalLiabilitiesAndEquity),
            valueColor: _gold,
            isBold: true,
          ),
          const SizedBox(height: 12),
          Text(
            isBalanced
                ? 'المعادلة المحاسبية متوازنة: الأصول = الالتزامات + حقوق الملكية.'
                : 'الفرق الحالي بين الجانبين: ${formatAmount(diff)}',
            style: GoogleFonts.cairo(
              color: isBalanced ? const Color(0xFF4ADE80) : Colors.amber,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatementRow extends StatelessWidget {
  final String title;
  final String value;
  final Color valueColor;
  final bool isBold;

  const _StatementRow({
    required this.title,
    required this.value,
    required this.valueColor,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontSize: isBold ? 14 : 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: GoogleFonts.cairo(
            color: valueColor,
            fontSize: isBold ? 14.5 : 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
