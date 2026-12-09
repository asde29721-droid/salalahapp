import 'dart:async';
import 'package:flutter/material.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';
import 'package:salalahapp/services/firestore_accounting_service.dart';
import 'package:salalahapp/screens/accounting/accounts_reports_screen.dart';
import 'package:salalahapp/screens/accounting/inventory_screen.dart';
import 'package:salalahapp/screens/accounting/journal_voucher_screen.dart';

class AccountingHomeScreen extends StatefulWidget {
  final String companyId;
  final String companyName;
  final AccountingService? accountingService;
  final FirestoreAccountingService? firestoreService;
  final List<AccountNode>? initialAccounts;
  final List<InventoryItem>? initialInventoryItems;
  final Map<AppCurrency, double>? initialExchangeRatesToYer;
  final UserRole currentRole;
  final String actorName;
  final String actorId;

  const AccountingHomeScreen({
    super.key,
    required this.companyId,
    this.companyName = 'صلالة هب للأعمال والتجارة',
    this.accountingService,
    this.firestoreService,
    this.initialAccounts,
    this.initialInventoryItems,
    this.initialExchangeRatesToYer,
    this.currentRole = UserRole.owner,
    this.actorName = 'أبو سالم',
    this.actorId = 'owner-user',
  });

  @override
  State<AccountingHomeScreen> createState() => _AccountingHomeScreenState();
}

class _AccountingHomeScreenState extends State<AccountingHomeScreen> {
  // الترتيب المعتمد للعملات الرئيسية: 1. الريال اليمني، 2. الريال السعودي، 3. الدولار الأمريكي
  static const List<AppCurrency> _primaryCurrencies = [
    AppCurrency.yer,
    AppCurrency.sar,
    AppCurrency.usd,
  ];

  late final FirestoreAccountingService _firestoreService =
      widget.firestoreService ??
      FirestoreAccountingService(engine: widget.accountingService);
  late final AccountingService _accountingService =
      widget.accountingService ?? _firestoreService.engine;

  late List<AccountNode> _accounts;
  late List<InventoryItem> _inventoryItems;
  List<JournalEntry> _entries = const [];
  late Map<AppCurrency, double> _exchangeRatesToYer;
  AppCurrency _selectedCurrency = AppCurrency.yer;

  StreamSubscription<List<AccountNode>>? _accountsSub;
  StreamSubscription<List<JournalEntry>>? _entriesSub;
  StreamSubscription<List<InventoryItem>>? _inventorySub;

  @override
  void initState() {
    super.initState();
    _accounts = List<AccountNode>.from(widget.initialAccounts ?? const []);
    _inventoryItems =
        List<InventoryItem>.from(widget.initialInventoryItems ?? const []);

    _exchangeRatesToYer = <AppCurrency, double>{
      AppCurrency.yer: 1.0,
      AppCurrency.sar: 1.0,
      AppCurrency.usd: 1.0,
      AppCurrency.aed: 1.0,
      AppCurrency.eur: 1.0,
      ...?widget.initialExchangeRatesToYer,
      AppCurrency.yer: 1.0,
    };

    _accountsSub =
        _firestoreService.watchAccounts(widget.companyId).listen((list) {
      if (mounted && list.isNotEmpty) {
        setState(() => _accounts = list);
      }
    });

    _entriesSub =
        _firestoreService.watchJournalEntries(widget.companyId).listen((list) {
      if (mounted) {
        setState(() => _entries = list);
      }
    });

    _inventorySub =
        _firestoreService.watchInventoryItems(widget.companyId).listen((list) {
      if (mounted && list.isNotEmpty) {
        setState(() => _inventoryItems = list);
      }
    });
  }

  @override
  void dispose() {
    _accountsSub?.cancel();
    _entriesSub?.cancel();
    _inventorySub?.cancel();
    super.dispose();
  }

  double _convertFromYer(double yerAmount) {
    if (_selectedCurrency == AppCurrency.yer) return yerAmount;
    final rate = _exchangeRatesToYer[_selectedCurrency] ?? 1.0;
    if (rate <= 0) return yerAmount;
    return yerAmount / rate;
  }

  String _formatAmount(double yerAmount) {
    final value = _convertFromYer(yerAmount);
    return '${value.toStringAsFixed(2)} ${_selectedCurrency.symbol}';
  }

  double get _totalInventoryYer => _inventoryItems.fold(
        0.0,
        (sum, item) => sum + (item.quantityOnHand * item.weightedAvgCostYer),
      );

  int get _postedEntriesCount => _entries
      .where((e) =>
          e.status == EntryStatus.posted || e.status == EntryStatus.locked)
      .length;

  Future<void> _editQuickFxRatesDialog() async {
    final sarCtrl = TextEditingController(
      text: (_exchangeRatesToYer[AppCurrency.sar] ?? 1.0).toStringAsFixed(2),
    );
    final usdCtrl = TextEditingController(
      text: (_exchangeRatesToYer[AppCurrency.usd] ?? 1.0).toStringAsFixed(2),
    );

    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: const Color(0xFF151E28),
            title: const Text(
              'أسعار الصرف مقابل الريال اليمني',
              style: TextStyle(color: Colors.white, fontSize: 15),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: sarCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'سعر الريال السعودي (SAR) بالريال اليمني',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: usdCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'سعر الدولار الأمريكي (USD) بالريال اليمني',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC89D3C),
                  foregroundColor: const Color(0xFF0E141B),
                ),
                onPressed: () {
                  final sar = double.tryParse(sarCtrl.text.trim());
                  final usd = double.tryParse(usdCtrl.text.trim());
                  setState(() {
                    _exchangeRatesToYer[AppCurrency.yer] = 1.0;
                    if (sar != null && sar > 0) {
                      _exchangeRatesToYer[AppCurrency.sar] = sar;
                    }
                    if (usd != null && usd > 0) {
                      _exchangeRatesToYer[AppCurrency.usd] = usd;
                    }
                  });
                  Navigator.of(ctx).pop();
                },
                child: const Text('حفظ الأسعار'),
              ),
            ],
          ),
        ),
      );
    } finally {
      sarCtrl.dispose();
      usdCtrl.dispose();
    }
  }

  void _openJournals() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JournalVoucherScreen(
          accountingService: _accountingService,
          firestoreService: _firestoreService,
          companyId: widget.companyId,
          accounts: _accounts,
          exchangeRatesToYer: Map<AppCurrency, double>.from(_exchangeRatesToYer),
          currentRole: widget.currentRole,
          actorName: widget.actorName,
          actorId: widget.actorId,
        ),
      ),
    );
  }

  void _openInventory() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => InventoryScreen(
          accountingService: _accountingService,
          firestoreService: _firestoreService,
          companyId: widget.companyId,
          accounts: _accounts,
          inventoryItems: _inventoryItems,
          exchangeRatesToYer: Map<AppCurrency, double>.from(_exchangeRatesToYer),
          selectedCurrency: _selectedCurrency,
          currentRole: widget.currentRole,
          actorName: widget.actorName,
          actorId: widget.actorId,
        ),
      ),
    );
  }

  void _openReports() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FinancialReportsScreen(
          companyName: widget.companyName,
          accounts: _accounts,
          entries: _entries,
          accountingService: _accountingService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _accountingService.buildFinancialSnapshot(
      accounts: _accounts,
      entries: _entries,
    );
    final isPeriodLocked =
        _accountingService.isDateInLockedPeriod(DateTime.now());

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E141B),
        appBar: AppBar(
          backgroundColor: const Color(0xFF151E28),
          foregroundColor: Colors.white,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.companyName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                'النظام المحاسبي الدولي المتكامل (IFRS / IAS)',
                style: TextStyle(fontSize: 11.5, color: Color(0xFFE5BE63)),
              ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: _editQuickFxRatesDialog,
              tooltip: 'تعديل أسعار الصرف',
              icon: const Icon(
                Icons.currency_exchange,
                color: Color(0xFFE5BE63),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            _buildQuickCurrencySwitcher(),
            const SizedBox(height: 10),
            _buildGovernanceBanner(
              isBalanced: snapshot.isTrialBalanceBalanced,
              isPeriodLocked: isPeriodLocked,
            ),
            const SizedBox(height: 12),
            _buildKpiGrid(snapshot),
            const SizedBox(height: 18),
            const Text(
              'الوحدات المحاسبية والرقابية',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            _buildModuleCard(
              title: 'القيود اليومية والرقابة المحاسبية',
              subtitle:
                  'ترحيل القيود المزدوجة، القيود العكسية، إقفال الفترات، وسجل التدقيق',
              badge: '$_postedEntriesCount قيد معتمد',
              icon: Icons.receipt_long_outlined,
              accent: const Color(0xFFE5BE63),
              onTap: _openJournals,
            ),
            _buildModuleCard(
              title: 'إدارة المخزون والتكلفة المرجحة (IAS 2)',
              subtitle:
                  'متابعة الأرصدة، الشراء والبيع، حساب المتوسط المرجح للتكلفة تلقائياً',
              badge: _formatAmount(_totalInventoryYer),
              icon: Icons.inventory_2_outlined,
              accent: const Color(0xFF4ADE80),
              onTap: _openInventory,
            ),
            _buildModuleCard(
              title: 'القوائم المالية الدولية (IFRS / IAS 1)',
              subtitle:
                  'ميزان المراجعة، قائمة الدخل، المركز المالي، وفروق أسعار الصرف',
              badge: snapshot.isTrialBalanceBalanced ? 'متوازن' : 'مراجعة',
              icon: Icons.analytics_outlined,
              accent: const Color(0xFF38BDF8),
              onTap: _openReports,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickCurrencySwitcher() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          const Text(
            'عملة العرض:',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _primaryCurrencies.map((currency) {
                  final selected = _selectedCurrency == currency;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      selected: selected,
                      label: Text('${currency.arabicName} (${currency.code})'),
                      selectedColor: const Color(0xFFC89D3C),
                      backgroundColor: const Color(0xFF101720),
                      labelStyle: TextStyle(
                        color: selected
                            ? const Color(0xFF0E141B)
                            : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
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

  Widget _buildGovernanceBanner({
    required bool isBalanced,
    required bool isPeriodLocked,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isBalanced
              ? const Color(0xFF4ADE80).withOpacity(0.45)
              : const Color(0xFFF87171).withOpacity(0.6),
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
              style: const TextStyle(color: Colors.white, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(FinancialSnapshot snapshot) {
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
          value: _formatAmount(snapshot.totalAssetsYer),
          color: const Color(0xFF38BDF8),
        ),
        _kpiTile(
          title: 'إجمالي الالتزامات',
          value: _formatAmount(snapshot.totalLiabilitiesYer),
          color: const Color(0xFFFBBF24),
        ),
        _kpiTile(
          title: 'حقوق الملكية',
          value: _formatAmount(snapshot.totalEquityYer),
          color: const Color(0xFFE5BE63),
        ),
        _kpiTile(
          title: 'صافي الدخل',
          value: _formatAmount(snapshot.netIncomeYer),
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
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: TextStyle(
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

  Widget _buildModuleCard({
    required String title,
    required String subtitle,
    required String badge,
    required IconData icon,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: accent.withOpacity(0.16),
          child: Icon(icon, color: accent),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
        trailing: Text(
          badge,
          style: TextStyle(
            color: accent,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
