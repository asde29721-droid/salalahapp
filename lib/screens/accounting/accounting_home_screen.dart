import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/accounting_models.dart';
import '../../services/accounting_service.dart';

class AccountingHomeScreen extends StatefulWidget {
  final UserRole initialRole;
  final String actorName;

  const AccountingHomeScreen({
    super.key,
    this.initialRole = UserRole.owner,
    this.actorName = 'عبدالواحد باحارث',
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
  late UserRole _currentRole;
  AppCurrency _selectedCurrency = AppCurrency.yer;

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
  final List<InventoryItem> _inventoryItems = const [
    InventoryItem(
      id: 'ITM-001',
      sku: 'OIL-20L-CP10',
      name: 'زيت نخيل نقي 20 لتر',
      unit: 'جركن',
      quantityOnHand: 250,
      weightedAvgCostYer: 28500,
      salePriceYer: 31500,
      preferredCurrency: AppCurrency.usd,
    ),
    InventoryItem(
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
  }

  double get _totalInventoryValueYer =>
      _inventoryItems.fold(0.0, (sum, item) => sum + item.totalStockValueYer);

  void _showStatusSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.cairo(color: Colors.white)),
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
      setState(() {});
      _showStatusSnackBar('تم إقفال الفترة المالية ${result.data} بنجاح.');
    } else {
      _showStatusSnackBar(result.errorMessage ?? 'تعذر إقفال الفترة.', isError: true);
    }
  }

  void _showSectionPreview(String title, String description) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: _royalGold, width: 1.2),
          ),
          title: Text(
            title,
            style: GoogleFonts.cairo(color: _royalGold, fontWeight: FontWeight.bold),
          ),
          content: Text(
            description,
            style: GoogleFonts.cairo(color: Colors.white70, height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('حسناً', style: GoogleFonts.cairo(color: _royalGold, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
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
            style: GoogleFonts.cairo(color: _royalGold, fontWeight: FontWeight.bold),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Chip(
                backgroundColor: _currentRole == UserRole.owner
                    ? _royalGold.withValues(alpha: 0.18)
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
                  border: Border.all(color: _royalGold.withValues(alpha: 0.6), width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مرحباً بك، ${widget.actorName}',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontSize: 18,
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

              const SizedBox(height: 20),

              // الأقسام المحاسبية الرئيسية
              Text(
                'أقسام النظام المحاسبي',
                style: GoogleFonts.cairo(color: _royalGold, fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.25,
                children: [
                  _buildModuleCard(
                    icon: Icons.account_tree_outlined,
                    title: 'شجرة الحسابات',
                    subtitle: '${_chartOfAccounts.length} حسابات (5 مستويات)',
                    onTap: () => _showSectionPreview(
                      'شجرة الحسابات (5 مستويات)',
                      'تشمل الأصول والالتزامات وحقوق الملكية والإيرادات والمصروفات مع التفريق بين الحسابات التجميعية والحسابات التي تقبل الترحيل المباشر.',
                    ),
                  ),
                  _buildModuleCard(
                    icon: Icons.receipt_long_outlined,
                    title: 'القيود والسندات',
                    subtitle: 'قيد مزدوج + حماية المرحّل',
                    onTap: () => _showSectionPreview(
                      'القيود والسندات اليومية',
                      'تعتمد القيد المزدوج المتوازن بالريال اليمني (YER) وتمنع حذف أو تعديل القيود المرحّلة أو المقفلة مباشرة.',
                    ),
                  ),
                  _buildModuleCard(
                    icon: Icons.inventory_2_outlined,
                    title: 'المخزون والأصناف',
                    subtitle: '${_inventoryItems.length} أصناف (متوسط مرجح)',
                    onTap: () => _showSectionPreview(
                      'المخزون والمتوسط المرجح',
                      'يحتسب متوسط تكلفة الصنف تلقائياً عند كل عملية شراء أو حركة مخزنية ويربط قيمة المخزون بالعملة الأساسية.',
                    ),
                  ),
                  _buildModuleCard(
                    icon: Icons.analytics_outlined,
                    title: 'التقارير وسجل التدقيق',
                    subtitle: '${_accountingService.auditLogs.length} سجل رقابي',
                    onTap: () => _showSectionPreview(
                      'التقارير المالية وسجل التدقيق',
                      'يوفر ميزان المراجعة والقوائم المالية الأساسية، ويوثق كل عملية وسجل رقابي باسم المستخدم ودوره.',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // أدوات الصلاحيات وإقفال الفترة للمالك
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _cardSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'إدارة الدور والصلاحيات',
                      style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: _royalGold),
                              foregroundColor: _royalGold,
                            ),
                            onPressed: () => setState(() => _currentRole = UserRole.owner),
                            child: Text('وضع المالك', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white54),
                              foregroundColor: Colors.white70,
                            ),
                            onPressed: () => setState(() => _currentRole = UserRole.employee),
                            child: Text('وضع الموظف', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _royalGold,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.lock_clock),
                      label: Text(
                        'إقفال الفترة المالية الحالية (للمالك فقط)',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                      onPressed: _handleLockCurrentMonth,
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

  Widget _buildModuleCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _cardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _royalGold.withValues(alpha: 0.35)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _royalGold, size: 32),
            const SizedBox(height: 8),
            Text(
              title,
              style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: GoogleFonts.cairo(color: Colors.white60, fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
