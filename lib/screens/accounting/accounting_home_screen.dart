import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/accounting_models.dart';
import '../../services/accounting_service.dart';
import '../../services/firestore_accounting_service.dart';
import 'accounts_reports_screen.dart';
import 'inventory_screen.dart';
import 'journal_voucher_screen.dart';

class AccountingHomeScreen extends StatefulWidget {
  final UserRole initialRole;
  final String actorName;
  final String? companyId;

  const AccountingHomeScreen({
    super.key,
    this.initialRole = UserRole.owner,
    this.actorName = 'عبدالواحد باحارث',
    this.companyId,
  });

  @override
  State<AccountingHomeScreen> createState() => _AccountingHomeScreenState();
}

class _AccountingHomeScreenState extends State<AccountingHomeScreen> {
  static const Color _bgMarbleBlack = Color(0xFF0A0A0C);
  static const Color _cardSurface = Color(0xFF141418);
  static const Color _royalGold = Color(0xFFD4AF37);
  static const Color _emeraldAccent = Color(0xFF25D366);

  final AccountingService _accountingService = AccountingService();
  final FirestoreAccountingService _firestoreService = FirestoreAccountingService();

  late UserRole _currentRole;
  late String _companyId;
  AppCurrency _selectedCurrency = AppCurrency.yer;
  StreamSubscription<List<InventoryItem>>? _inventorySub;
  StreamSubscription>? _settingsSub;

  // أسعار صرف استرشادية مقابل الريال اليمني (YER) قابلة للتحديث اليومي
  final Map<AppCurrency, double> _exchangeRatesToYer = {
    AppCurrency.yer: 1.0,
    AppCurrency.usd: 1620.0,
    AppCurrency.sar: 431.0,
    AppCurrency.aed: 441.0,
    AppCurrency.eur: 1750.0,
  };

  // عينة أولية لشجرة الحسابات (5 مستويات)
  final List<AccountNode> _chartOfAccounts = const [
    AccountNode(
      id: 'ACC-1',
      code: '1',
      name: 'الأصول',
      level: 1,
      type: AccountType.asset,
      allowsDirectPosting: false,
    ),
    AccountNode(
      id: 'ACC-11',
      code: '11',
      name: 'الأصول المتداولة',
      level: 2,
      parentId: 'ACC-1',
      type: AccountType.asset,
      allowsDirectPosting: false,
    ),
    AccountNode(
      id: 'ACC-1101',
      code: '1101',
      name: 'الصندوق الرئيسي (ريال يمني)',
      level: 3,
      parentId: 'ACC-11',
      type: AccountType.asset,
      currency: AppCurrency.yer,
      allowsDirectPosting: true,
    ),
    AccountNode(
      id: 'ACC-1102',
      code: '1102',
      name: 'المخزون السلعي (المتوسط المرجح)',
      level: 3,
      parentId: 'ACC-11',
      type: AccountType.asset,
      currency: AppCurrency.yer,
      allowsDirectPosting: true,
    ),
    AccountNode(
      id: 'ACC-2',
      code: '2',
      name: 'الالتزامات والخصوم',
      level: 1,
      type: AccountType.liability,
      allowsDirectPosting: false,
    ),
    AccountNode(
      id: 'ACC-3',
      code: '3',
      name: 'حقوق الملكية',
      level: 1,
      type: AccountType.equity,
      allowsDirectPosting: false,
    ),
    AccountNode(
      id: 'ACC-4',
      code: '4',
      name: 'الإيرادات',
      level: 1,
      type: AccountType.revenue,
      allowsDirectPosting: false,
    ),
    AccountNode(
      id: 'ACC-5',
      code: '5',
      name: 'المصروفات',
      level: 1,
      type: AccountType.expense,
      allowsDirectPosting: false,
    ),
  ];

  // عينة أولية للأصناف والمخزون
  List<InventoryItem> _inventoryItems = [
    const InventoryItem(
      id: 'ITM-001',
      sku: 'OIL-20L-CP10',
      name: 'زيت نخيل نقي 20 لتر',
      unit: 'جركن',
      quantityOnHand: 250,
      weightedAvgCostYer: 28500,
      salePriceYer: 31500,
      preferredCurrency: AppCurrency.usd,
    ),
    const InventoryItem(
      id: 'ITM-002',
      sku: 'BEV-CAN-330',
      name: 'مشروبات غازية معلبة 330 مل',
      unit: 'كرتون',
      quantityOnHand: 400,
      weightedAvgCostYer: 9200,
      salePriceYer: 10800,
      preferredCurrency: AppCurrency.yer,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _currentRole = widget.initialRole;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    _companyId = widget.companyId ??
        (uid != null && uid.isNotEmpty ? 'user_$uid' : 'salalah_default_company');
    _initCloudSync();
  }

  Future<void> _initCloudSync() async {
    try {
      await _firestoreService.ensureDefaultCompanyData(
        companyId: _companyId,
        companyName: 'صلالة للمحاسبة',
        defaultAccounts: _chartOfAccounts,
        defaultInventory: _inventoryItems,
        defaultRatesToYer: _exchangeRatesToYer,
      );
    } catch (_) {}

    _inventorySub = _firestoreService.watchInventoryItems(_companyId).listen(
      (items) {
        if (!mounted || items.isEmpty) return;
        setState(() => _inventoryItems = items);
      },
      onError: (_) {},
    );

    _settingsSub = _firestoreService.watchSettings(_companyId).listen(
      (data) {
        if (!mounted) return;
        final rates = data['exchangeRatesToYer'];
        if (rates is Map) {
          setState(() {
            for (final c in AppCurrency.values) {
              final raw = rates[c.code];
              if (raw is num && raw > 0) {
                _exchangeRatesToYer[c] = raw.toDouble();
              }
            }
          });
        }
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _inventorySub?.cancel();
    _settingsSub?.cancel();
    super.dispose();
  }

  double get _totalInventoryValueYer =>
      _inventoryItems.fold(0.0, (sum, item) => sum + item.totalStockValueYer);

  void _showStatusSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: isError ? Colors.red[800] : Colors.green[800],
      ),
    );
  }

  void _handleLockCurrentMonth() {
    final now = DateTime.now();
    final result = _accountingService.lockPeriod(
      year: now.year,
      month: now.month,
      actorId: 'USR-01',
      actorName: widget.actorName,
      actorRole: _currentRole,
    );

    if (result.isSuccess) {
      _firestoreService.saveLockedPeriods(_companyId, _accountingService.lockedPeriods).catchError((_) {});
      if (_accountingService.auditLogs.isNotEmpty) {
        _firestoreService.saveAuditLog(_companyId, _accountingService.auditLogs.last).catchError((_) {});
      }
      setState(() {});
      _showStatusSnackBar('تم إقفال الفترة المالية ${result.data} بنجاح.');
    } else {
      _showStatusSnackBar(result.errorMessage ?? 'تعذر إقفال الفترة.', isError: true);
    }
  }

  void _openJournalScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JournalVoucherScreen(
          accountingService: _accountingService,
          firestoreService: _firestoreService,
          companyId: _companyId,
          accounts: _chartOfAccounts,
          exchangeRatesToYer: _exchangeRatesToYer,
          currentRole: _currentRole,
          actorName: widget.actorName,
        ),
      ),
    ).then((_) => setState(() {}));
  }

  void _openInventoryScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InventoryScreen(
          accountingService: _accountingService,
          firestoreService: _firestoreService,
          companyId: _companyId,
          initialItems: _inventoryItems,
          exchangeRatesToYer: _exchangeRatesToYer,
          selectedCurrency: _selectedCurrency,
          currentRole: _currentRole,
          actorName: widget.actorName,
        ),
      ),
    ).then((_) => setState(() {}));
  }

  void _openAccountsAndReportsScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AccountsReportsScreen(
          accountingService: _accountingService,
          accounts: _chartOfAccounts,
          inventoryItems: _inventoryItems,
          exchangeRatesToYer: _exchangeRatesToYer,
          selectedCurrency: _selectedCurrency,
        ),
      ),
    ).then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final rateToYer = _exchangeRatesToYer[_selectedCurrency] ?? 1.0;
    final convertedStockValue = _totalInventoryValueYer / rateToYer;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgMarbleBlack,
        appBar: AppBar(
          backgroundColor: _cardSurface,
          elevation: 0,
          title: Text(
            'صلالة للمحاسبة',
            style: GoogleFonts.cairo(color: _royalGold, fontWeight: FontWeight.bold, fontSize: 20),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Chip(
                backgroundColor: _currentRole == UserRole.owner
                    ? _royalGold.withOpacity(0.18)
                    : Colors.white12,
                side: BorderSide(
                  color: _currentRole == UserRole.owner ? _royalGold : Colors.white38,
                ),
                label: Text(
                  _currentRole == UserRole.owner ? 'الصلاحية: مالك' : 'الصلاحية: موظف',
                  style: GoogleFonts.cairo(
                    color: _currentRole == UserRole.owner ? _royalGold : Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // بطاقة الترحيب والعملة الأساسية
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _royalGold.withOpacity(0.65), width: 1.3),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مرحباً بك، ${widget.actorName}',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'العملة الأساسية للنظام: الريال اليمني (YER) — دعم 5 عملات وأسعار صرف مستقلة',
                      style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _buildKpiBox(
                            label: 'قيمة المخزون (بالأساس YER)',
                            value: '${_totalInventoryValueYer.toStringAsFixed(0)} ر.ي',
                            valueColor: _royalGold,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildKpiBox(
                            label: 'المعادل بـ (${_selectedCurrency.code})',
                            value: '${convertedStockValue.toStringAsFixed(2)} ${_selectedCurrency.symbol}',
                            valueColor: _emeraldAccent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // شريط اختيار العملة وعرض سعر الصرف
              Text(
                'العملات المعتمدة وسعر الصرف مقابل الريال اليمني',
                style: GoogleFonts.cairo(color: _royalGold, fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppCurrency.values.map((currency) {
                  final selected = currency == _selectedCurrency;
                  return ChoiceChip(
                    selected: selected,
                    selectedColor: _royalGold,
                    backgroundColor: _cardSurface,
                    label: Text(
                      '${currency.code} (${currency.arabicName})',
                      style: GoogleFonts.cairo(
                        color: selected ? Colors.black : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    onSelected: (_) => setState(() => _selectedCurrency = currency),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Text(
                'سعر الصرف الحالي لـ (${_selectedCurrency.arabicName}): $rateToYer ر.ي',
                style: GoogleFonts.cairo(color: Colors.white60, fontSize: 12),
              ),

              const SizedBox(height: 22),

              // أزرار الأقسام المحاسبية الضخمة والفخمة
              Text(
                'الدخول السريع إلى الأقسام المحاسبية',
                style: GoogleFonts.cairo(color: _royalGold, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              _buildMegaActionButton(
                icon: Icons.receipt_long_rounded,
                title: 'القيود والسندات اليومية',
                subtitle: 'قيد مزدوج متوازن + عملات متعددة + حماية القيود المرحّلة',
                filledGold: true,
                onTap: _openJournalScreen,
              ),
              const SizedBox(height: 12),

              _buildMegaActionButton(
                icon: Icons.inventory_2_rounded,
                title: 'المخزون والمتوسط المرجح',
                subtitle: 'إدارة الأصناف + تسجيل التوريد + احتساب المتوسط المرجح للتكلفة',
                filledGold: false,
                onTap: _openInventoryScreen,
              ),
              const SizedBox(height: 12),

              _buildMegaActionButton(
                icon: Icons.account_tree_rounded,
                title: 'شجرة الحسابات والتقارير والرقابة',
                subtitle: '5 مستويات محاسبية + ملخص المراكز المالية + سجل التدقيق',
                filledGold: false,
                onTap: _openAccountsAndReportsScreen,
              ),

              const SizedBox(height: 22),

              // أدوات الصلاحيات وإقفال الفترة للمالك
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'إدارة الدور والصلاحيات',
                      style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: _royalGold, width: 1.4),
                                foregroundColor: _royalGold,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () => setState(() => _currentRole = UserRole.owner),
                              child: Text('وضع المالك', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.white54),
                                foregroundColor: Colors.white70,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () => setState(() => _currentRole = UserRole.employee),
                              child: Text('وضع الموظف', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 54,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _royalGold,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.lock_clock_rounded, size: 22),
                        label: Text(
                          'إقفال الفترة المالية الحالية (للمالك فقط)',
                          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        onPressed: _handleLockCurrentMonth,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMegaActionButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool filledGold,
    required VoidCallback onTap,
  }) {
    final bgColor = filledGold ? _royalGold : _cardSurface;
    final titleColor = filledGold ? Colors.black : Colors.white;
    final subtitleColor = filledGold ? Colors.black87 : Colors.white60;
    final iconColor = filledGold ? Colors.black : _royalGold;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 78),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: filledGold ? _royalGold : _royalGold.withOpacity(0.55),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: filledGold ? Colors.black.withOpacity(0.12) : _bgMarbleBlack,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.cairo(
                        color: titleColor,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.cairo(
                        color: subtitleColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_back_ios_new_rounded, color: iconColor, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKpiBox({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _bgMarbleBlack,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.cairo(color: Colors.white60, fontSize: 11)),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.cairo(color: valueColor, fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
