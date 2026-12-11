import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';
import 'package:salalahapp/widgets/accounting/financial_report_cards.dart';

class FinancialReportsScreen extends StatefulWidget {
  final String companyName;
  final List<AccountNode> accounts;
  final List<JournalEntry> entries;
  final AccountingService? accountingService;
  final Map<AppCurrency, double>? exchangeRatesToYer;
  final AppCurrency? initialCurrency;

  const FinancialReportsScreen({
    super.key,
    required this.companyName,
    required this.accounts,
    required this.entries,
    this.accountingService,
    this.exchangeRatesToYer,
    this.initialCurrency,
  });

  @override
  State<FinancialReportsScreen> createState() => _FinancialReportsScreenState();
}

class _FinancialReportsScreenState extends State<FinancialReportsScreen> {
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  int _selectedReportIndex = 0;
  late AppCurrency _selectedCurrency;
  late Map<AppCurrency, double> _ratesToYer;

  late final AccountingService _service =
      widget.accountingService ?? AccountingService();

  @override
  void initState() {
    super.initState();
    _ratesToYer = <AppCurrency, double>{
      AppCurrency.sar: 1.0,
      AppCurrency.usd: 1.0,
      AppCurrency.eur: 1.0,
      ...?widget.exchangeRatesToYer,
      AppCurrency.yer: 1.0,
    };

    final candidate = widget.initialCurrency ?? AppCurrency.yer;
    _selectedCurrency = AppCurrency.primaryCurrencies.contains(candidate)
        ? candidate
        : AppCurrency.yer;
  }

  double _convertFromYer(double yerAmount) {
    if (_selectedCurrency == AppCurrency.yer) return yerAmount;
    final rate = _ratesToYer[_selectedCurrency] ?? 1.0;
    if (rate <= 0) return yerAmount;
    return yerAmount / rate;
  }

  String _formatAmountFromYer(double yerAmount) {
    final converted = _convertFromYer(yerAmount);
    final isNeg = converted < 0;
    final absVal = converted.abs();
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
    return '${isNeg ? '-' : ''}$formattedInt.$decPart ${_selectedCurrency.symbol}';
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
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _cardDark,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'التقارير المالية المعتمدة (IFRS / IAS)',
                style: GoogleFonts.cairo(
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${widget.companyName} • العملة: ${_selectedCurrency.arabicName} (${_selectedCurrency.code})',
                style: GoogleFonts.cairo(fontSize: 11.5, color: _gold),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            _buildTopBalanceBanner(snapshot),
            _buildCurrencySelectorStrip(),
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
    final diffYer =
        snapshot.trialBalanceDebitYer - snapshot.trialBalanceCreditYer;
    final statusColor =
        balanced ? const Color(0xFF1F8A5B) : const Color(0xFFB83232);
    final statusText = balanced
        ? 'ميزان المراجعة متوازن (إجمالي المدين يساوي إجمالي الدائن)'
        : 'تنبيه: يوجد فرق في ميزان المراجعة بمقدار ${_formatAmountFromYer(diffYer.abs())}';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: statusColor.withAlpha(40),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: statusColor.withAlpha(165)),
      ),
      child: Row(
        children: [
          Icon(
            balanced ? Icons.verified_outlined : Icons.warning_amber_rounded,
            color: balanced
                ? const Color(0xFF4ADE80)
                : const Color(0xFFF87171),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              statusText,
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencySelectorStrip() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          Text(
            'العملة:',
            style: GoogleFonts.cairo(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: AppCurrency.primaryCurrencies.map((currency) {
                  final selected = _selectedCurrency == currency;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      selected: selected,
                      label: Text('${currency.arabicName} (${currency.code})'),
                      selectedColor: _gold,
                      backgroundColor: _cardDark,
                      labelStyle: GoogleFonts.cairo(
                        color: selected ? Colors.black : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                      ),
                      onSelected: (_) {
                        setState(() => _selectedCurrency = currency);
                      },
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
                    color: active ? _gold : _cardDark,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: active ? _gold : Colors.white12,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    tabs[index],
                    style: GoogleFonts.cairo(
                      color: active ? Colors.black : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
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
        return IncomeStatementCard(
          snapshot: snapshot,
          formatAmount: _formatAmountFromYer,
        );
      case 2:
        return BalanceSheetCard(
          snapshot: snapshot,
          formatAmount: _formatAmountFromYer,
        );
      case 0:
      default:
        return TrialBalanceCard(
          snapshot: snapshot,
          formatAmount: _formatAmountFromYer,
          accountTypeLabel: _accountTypeLabel,
        );
    }
  }
}
