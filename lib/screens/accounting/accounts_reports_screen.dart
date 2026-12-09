import 'package:flutter/material.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';

class FinancialReportsScreen extends StatefulWidget {
  final String companyName;
  final List<AccountNode> accounts;
  final List<JournalEntry> entries;
  final AccountingService? accountingService;

  const FinancialReportsScreen({
    super.key,
    required this.companyName,
    required this.accounts,
    required this.entries,
    this.accountingService,
  });

  @override
  State<FinancialReportsScreen> createState() => _FinancialReportsScreenState();
}

class _FinancialReportsScreenState extends State<FinancialReportsScreen> {
  int _selectedReportIndex = 0;

  late final AccountingService _service =
      widget.accountingService ?? AccountingService();

  String _formatYer(double amount) {
    final isNeg = amount < 0;
    final absVal = amount.abs();
    final parts = absVal.toStringAsFixed(2).split('.');
    final intPart = parts[0];
    final decPart = parts[1];

    final buf = StringBuffer();
    var count = 0;
    for (var i = intPart.length - 1; i >= 0; i--) {
      buf.write(intPart[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buf.write(',');
      }
    }
    final formattedInt = buf.toString().split('').reversed.join();
    return '${isNeg ? '-' : ''}$formattedInt.$decPart ر.ي';
  }

  String _accountTypeLabel(AccountType type) {
    switch (type) {
      case AccountType.asset:
        return 'أصول';
      case AccountType.liability:
        return 'التزامات';
      case AccountType.equity:
        return 'حقوق ملكية';
      case AccountType.revenue:
        return 'إيرادات';
      case AccountType.expense:
        return 'مصروفات';
    }
  }

  @override
  Widget build(BuildContext context) {
    final FinancialSnapshot snapshot = _service.buildFinancialSnapshot(
      accounts: widget.accounts,
      entries: widget.entries,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E141B),
        appBar: AppBar(
          backgroundColor: const Color(0xFF151E28),
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'التقارير المالية المعتمدة (IFRS / IAS)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Text(
                '${widget.companyName} • العملة الأساسية: الريال اليمني (YER)',
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            _buildTopBalanceBanner(snapshot),
            _buildReportSelectorBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: _buildSelectedReportContent(snapshot),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBalanceBanner(FinancialSnapshot snapshot) {
    final balanced = snapshot.isTrialBalanceBalanced;
    final statusColor =
        balanced ? const Color(0xFF1F8A5B) : const Color(0xFFB83232);
    final statusText = balanced
        ? 'ميزان المراجعة متوازن (المدين يساوي الدائن)'
        : 'تنبيه: يوجد فرق في ميزان المراجعة';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: statusColor.withOpacity(0.65)),
      ),
      child: Row(
        children: [
          Icon(
            balanced ? Icons.verified_outlined : Icons.warning_amber_rounded,
            color: balanced ? const Color(0xFF4ADE80) : const Color(0xFFF87171),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              statusText,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportSelectorBar() {
    final tabs = ['ميزان المراجعة', 'قائمة الدخل', 'المركز المالي'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final active = _selectedReportIndex == index;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: index < tabs.length - 1 ? 8 : 0,
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() => _selectedReportIndex = index),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: active
                        ? const Color(0xFFC89D3C)
                        : const Color(0xFF18222F),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: active
                          ? const Color(0xFFE5BE63)
                          : Colors.white12,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    tabs[index],
                    style: TextStyle(
                      color: active ? const Color(0xFF0E141B) : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSelectedReportContent(FinancialSnapshot snapshot) {
    switch (_selectedReportIndex) {
      case 1:
        return _buildIncomeStatementCard(snapshot);
      case 2:
        return _buildBalanceSheetCard(snapshot);
      case 0:
      default:
        return _buildTrialBalanceCard(snapshot);
    }
  }

  Widget _buildTrialBalanceCard(FinancialSnapshot snapshot) {
    final postingRows = snapshot.accountBalances
        .where((row) => row.account.allowsDirectPosting)
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.all(14),
            child: Text(
              'ميزان المراجعة (Trial Balance)',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Divider(height: 1, color: Colors.white12),
          if (postingRows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'لا توجد حسابات قابلة للترحيل المباشر لعرضها.',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFF1D2937),
                ),
                columns: const [
                  DataColumn(
                    label: Text('الرمز', style: TextStyle(color: Colors.amber)),
                  ),
                  DataColumn(
                    label: Text('الحساب', style: TextStyle(color: Colors.amber)),
                  ),
                  DataColumn(
                    label: Text('النوع', style: TextStyle(color: Colors.amber)),
                  ),
                  DataColumn(
                    label: Text('مدين', style: TextStyle(color: Colors.amber)),
                  ),
                  DataColumn(
                    label: Text('دائن', style: TextStyle(color: Colors.amber)),
                  ),
                  DataColumn(
                    label: Text(
                      'الرصيد الصافي',
                      style: TextStyle(color: Colors.amber),
                    ),
                  ),
                ],
                rows: postingRows.map((row) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          row.account.code,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                      DataCell(
                        Text(
                          row.account.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          _accountTypeLabel(row.account.type),
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                      DataCell(
                        Text(
                          _formatYer(row.debitTotalYer),
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      DataCell(
                        Text(
                          _formatYer(row.creditTotalYer),
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      DataCell(
                        Text(
                          _formatYer(row.netBalanceYer),
                          style: const TextStyle(
                            color: Color(0xFFE5BE63),
                            fontWeight: FontWeight.bold,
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
              spacing: 16,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              children: [
                _metricChip(
                  label: 'إجمالي المدين',
                  value: _formatYer(snapshot.trialBalanceDebitYer),
                  accent: const Color(0xFF38BDF8),
                ),
                _metricChip(
                  label: 'إجمالي الدائن',
                  value: _formatYer(snapshot.trialBalanceCreditYer),
                  accent: const Color(0xFF4ADE80),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncomeStatementCard(FinancialSnapshot snapshot) {
    final isProfit = snapshot.netIncomeYer >= 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'قائمة الدخل (الأرباح والخسائر)',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          _statementRow(
            title: 'إجمالي الإيرادات',
            value: _formatYer(snapshot.totalRevenueYer),
            valueColor: const Color(0xFF4ADE80),
          ),
          const SizedBox(height: 10),
          _statementRow(
            title: 'إجمالي المصروفات',
            value: _formatYer(snapshot.totalExpensesYer),
            valueColor: const Color(0xFFF87171),
          ),
          const Divider(height: 24, color: Colors.white24),
          _statementRow(
            title: isProfit ? 'صافي الربح للفترة' : 'صافي الخسارة للفترة',
            value: _formatYer(snapshot.netIncomeYer),
            valueColor: isProfit
                ? const Color(0xFFE5BE63)
                : const Color(0xFFF87171),
            isBold: true,
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceSheetCard(FinancialSnapshot snapshot) {
    final totalLiabilitiesAndEquity =
        snapshot.totalLiabilitiesYer + snapshot.totalEquityYer;
    final diff = (snapshot.totalAssetsYer - totalLiabilitiesAndEquity).abs();
    final isBalanced = diff < 0.01;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'قائمة المركز المالي (الميزانية العمومية)',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          _statementRow(
            title: 'إجمالي الأصول',
            value: _formatYer(snapshot.totalAssetsYer),
            valueColor: const Color(0xFF38BDF8),
            isBold: true,
          ),
          const Divider(height: 22, color: Colors.white12),
          _statementRow(
            title: 'إجمالي الالتزامات',
            value: _formatYer(snapshot.totalLiabilitiesYer),
            valueColor: const Color(0xFFF87171),
          ),
          const SizedBox(height: 10),
          _statementRow(
            title: 'إجمالي حقوق الملكية (شاملاً صافي الربح/الخسارة)',
            value: _formatYer(snapshot.totalEquityYer),
            valueColor: const Color(0xFF4ADE80),
          ),
          const Divider(height: 22, color: Colors.white24),
          _statementRow(
            title: 'إجمالي الالتزامات وحقوق الملكية',
            value: _formatYer(totalLiabilitiesAndEquity),
            valueColor: const Color(0xFFE5BE63),
            isBold: true,
          ),
          const SizedBox(height: 12),
          Text(
            isBalanced
                ? 'المعادلة المحاسبية متوازنة: الأصول = الالتزامات + حقوق الملكية.'
                : 'الفرق الحالي بين الجانبين: ${_formatYer(diff)}',
            style: TextStyle(
              color: isBalanced ? const Color(0xFF4ADE80) : Colors.amber,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statementRow({
    required String title,
    required String value,
    required Color valueColor,
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontSize: isBold ? 14.5 : 13.5,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: isBold ? 15 : 13.5,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ],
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
        color: const Color(0xFF1D2937),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11.5),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}
