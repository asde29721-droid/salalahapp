import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/screens/accounting/accounts_reports_screen.dart';
import 'package:salalahapp/screens/accounting/inventory_screen.dart';
import 'package:salalahapp/screens/accounting/journal_voucher_screen.dart';
import 'package:salalahapp/services/accounting_service.dart';
import 'package:salalahapp/services/firestore_accounting_service.dart';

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
  final VoidCallback? onOpenChat;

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
    this.onOpenChat,
  });

  @override
  State<AccountingHomeScreen> createState() => _AccountingHomeScreenState();
}

class _AccountingHomeScreenState extends State<AccountingHomeScreen> {
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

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

  /// بوابة الشات مغلقة افتراضياً لحفظ البطارية والذاكرة أثناء العمل المحاسبي
  bool _isChatGateEnabled = false;

  StreamSubscription<List<AccountNode>>? _accountsSub;
  StreamSubscription<List<JournalEntry>>? _entriesSub;
  StreamSubscription<List<InventoryItem>>? _inventorySub;
  StreamSubscription<CurrencyRateMap>? _ratesSub;

  @override
  void initState() {
    super.initState();
    _accounts = List<AccountNode>.from(widget.initialAccounts ?? const []);
    _inventoryItems =
        List<InventoryItem>.from(widget.initialInventoryItems ?? const []);

    _exchangeRatesToYer = <AppCurrency, double>{
      AppCurrency.sar: 1.0,
      AppCurrency.usd: 1.0,
      AppCurrency.eur: 1.0,
      AppCurrency.aed: 1.0,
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

    _ratesSub = _firestoreService
        .watchExchangeRates(
          widget.companyId,
          fallbackRates: _exchangeRatesToYer,
        )
        .listen((rates) {
      if (mounted) {
        setState(() => _exchangeRatesToYer = rates);
      }
    });
  }

  @override
  void dispose() {
    _accountsSub?.cancel();
    _entriesSub?.cancel();
    _inventorySub?.cancel();
    _ratesSub?.cancel();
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
      .where(
        (e) => e.status == EntryStatus.posted || e.status == EntryStatus.locked,
      )
      .length;

  void _handleOpenChat() {
    if (!_isChatGateEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'بوابة الشات مغلقة حالياً لتوفير البطارية. فعّل المفتاح أولاً للدخول.',
            style: GoogleFonts.cairo(color: Colors.white, fontSize: 12),
          ),
          backgroundColor: const Color(0xFF22222A),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (widget.onOpenChat != null) {
      widget.onOpenChat!();
    } else {
      Navigator.of(context).pushNamed('/chat');
    }
  }

  Future<void> _editQuickFxRatesDialog() async {
    final sarCtrl = TextEditingController(
      text: (_exchangeRatesToYer[AppCurrency.sar] ?? 1.0).toStringAsFixed(2),
    );
    final usdCtrl = TextEditingController(
      text: (_exchangeRatesToYer[AppCurrency.usd] ?? 1.0).toStringAsFixed(2),
    );
    final eurCtrl = TextEditingController(
      text: (_exchangeRatesToYer[AppCurrency.eur] ?? 1.0).toStringAsFixed(2),
    );

    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: _cardDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(
                color: Color.fromRGBO(212, 175, 55, 0.35),
              ),
            ),
            title: Text(
              'أسعار الصرف مقابل الريال اليمني',
              style: GoogleFonts.cairo(
                color: _gold,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _fxField(sarCtrl, 'الريال السعودي (SAR) بالريال اليمني'),
                  const SizedBox(height: 10),
                  _fxField(usdCtrl, 'الدولار الأمريكي (USD) بالريال اليمني'),
                  const SizedBox(height: 10),
                  _fxField(eurCtrl, 'اليورو (EUR) بالريال اليمني'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(
                  'إلغاء',
                  style: GoogleFonts.cairo(color: Colors.white60),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: Colors.black,
                ),
                onPressed: () async {
                  final sar = double.tryParse(sarCtrl.text.trim());
                  final usd = double.tryParse(usdCtrl.text.trim());
                  final eur = double.tryParse(eurCtrl.text.trim());

                  final updated =
                      Map<AppCurrency, double>.from(_exchangeRatesToYer);
                  updated[AppCurrency.yer] = 1.0;
                  if (sar != null && sar > 0) updated[AppCurrency.sar] = sar;
                  if (usd != null && usd > 0) updated[AppCurrency.usd] = usd;
                  if (eur != null && eur > 0) updated[AppCurrency.eur] = eur;

                  setState(() => _exchangeRatesToYer = updated);
                  Navigator.of(ctx).pop();

                  await _firestoreService.saveExchangeRates(
                    companyId: widget.companyId,
                    ratesToYer: updated,
                    actorId: widget.actorId,
                    actorName: widget.actorName,
                    actorRole: widget.currentRole,
                  );
                },
                child: Text(
                  'حفظ الأسعار',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    } finally {
      sarCtrl.dispose();
      usdCtrl.dispose();
      eurCtrl.dispose();
    }
  }

  Widget _fxField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: GoogleFonts.cairo(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.cairo(color: Colors.white70, fontSize: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _gold),
        ),
      ),
    );
  }

  void _openJournals() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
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
      MaterialPageRoute<void>(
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
      MaterialPageRoute<void>(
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
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _cardDark,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.companyName,
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'النظام المحاسبي الدولي المتكامل (IFRS / IAS)',
                style: GoogleFonts.cairo(fontSize: 11, color: _gold),
              ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: _editQuickFxRatesDialog,
              tooltip: 'تعديل أسعار الصرف',
              icon: const Icon(Icons.currency_exchange, color: _gold),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            _buildChatGateBanner(),
            const SizedBox(height: 10),
            _buildQuickCurrencySwitcher(),
            const SizedBox(height: 10),
            _buildGovernanceBanner(
              isBalanced: snapshot.isTrialBalanceBalanced,
              isPeriodLocked: isPeriodLocked,
            ),
            const SizedBox(height: 12),
            _buildKpiGrid(snapshot),
            const SizedBox(height: 18),
            Text(
              'الوحدات المحاسبية والرقابية',
              style: GoogleFonts.cairo(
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
              accent: _gold,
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

  /// بطاقة بوابة الشات الذكية (إغلاق تام لمحرك الدردشة أثناء المحاسبة)
  Widget _buildChatGateBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _isChatGateEnabled
              ? const Color.fromRGBO(212, 175, 55, 0.55)
              : Colors.white12,
        ),
      ),
      child: Row(
        children: [
          Icon(
            _isChatGateEnabled
                ? Icons.chat_bubble_outline_rounded
                : Icons.battery_saver_rounded,
            color: _isChatGateEnabled ? _gold : const Color(0xFF4ADE80),
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isChatGateEnabled
                      ? 'بوابة الشات: مفتوحة'
                      : 'بوابة الشات: مغلقة (توفير البطارية)',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _isChatGateEnabled
                      ? 'يمكنك الدخول إلى صلالة شات الآن'
                      : 'محرك الدردشة مجمّد تماماً لأعلى سرعة وخفة',
                  style: GoogleFonts.cairo(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          if (_isChatGateEnabled)
            TextButton(
              onPressed: _handleOpenChat,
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
            value: _isChatGateEnabled,
            activeColor: _gold,
            onChanged: (val) => setState(() => _isChatGateEnabled = val),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickCurrencySwitcher() {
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
                  final selected = _selectedCurrency == currency;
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
          color: _gold,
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
