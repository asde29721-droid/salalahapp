import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/accounting_models.dart';
import '../../services/accounting_service.dart';
import '../../services/firestore_accounting_service.dart';

class AccountsReportsScreen extends StatefulWidget {
  final AccountingService accountingService;
  final FirestoreAccountingService? firestoreService;
  final String? companyId;
  final List<AccountNode> accounts;
  final List<InventoryItem> inventoryItems;
  final Map<AppCurrency, double> exchangeRatesToYer;
  final AppCurrency selectedCurrency;

  const AccountsReportsScreen({
    super.key,
    required this.accountingService,
    this.firestoreService,
    this.companyId,
    required this.accounts,
    required this.inventoryItems,
    required this.exchangeRatesToYer,
    required this.selectedCurrency,
  });

  @override
  State<AccountsReportsScreen> createState() => _AccountsReportsScreenState();
}

class _AccountsReportsScreenState extends State<AccountsReportsScreen> {
  static const Color _bgMarbleBlack = Color(0xFF0A0A0C);
  static const Color _cardSurface = Color(0xFF141418);
  static const Color _royalGold = Color(0xFFD4AF37);
  static const Color _emeraldAccent = Color(0xFF25D366);

  int _selectedLevelFilter = 0; // 0 = الكل، 1..5 = مستوى محدد
  List<AuditLogRecord> _cloudLogs = [];
  List<String> _cloudLockedPeriods = [];
  StreamSubscription<List<AuditLogRecord>>? _logsSub;
  StreamSubscription<JsonMap>? _settingsSub;

  @override
  void initState() {
    super.initState();
    _cloudLogs = List.from(widget.accountingService.auditLogs);
    _cloudLockedPeriods = widget.accountingService.lockedPeriods.toList()..sort();
    _bindCloudStreams();
  }

  void _bindCloudStreams() {
    final fs = widget.firestoreService;
    final cid = widget.companyId;
    if (fs == null || cid == null) return;

    _logsSub = fs.watchAuditLogs(cid).listen(
      (logs) {
        if (!mounted) return;
        setState(() => _cloudLogs = logs);
      },
      onError: (_) {},
    );

    _settingsSub = fs.watchSettings(cid).listen(
      (data) {
        if (!mounted) return;
        final locked = data['lockedPeriods'];
        if (locked is List) {
          setState(() {
            _cloudLockedPeriods = locked.map((e) => e.toString()).toList()..sort();
          });
        }
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _logsSub?.cancel();
    _settingsSub?.cancel();
    super.dispose();
  }

  String _accountTypeArabic(AccountType type) {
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
    final filteredAccounts = _selectedLevelFilter == 0
        ? widget.accounts
        : widget.accounts.where((a) => a.level == _selectedLevelFilter).toList();

    final totalInventoryYer =
        widget.inventoryItems.fold(0.0, (sum, item) => sum + item.totalStockValueYer);
    final rate = widget.exchangeRatesToYer[widget.selectedCurrency] ?? 1.0;
    final convertedInventory = totalInventoryYer / rate;
    final logs = _cloudLogs.isNotEmpty ? _cloudLogs : widget.accountingService.auditLogs;
    final lockedPeriods = _cloudLockedPeriods.isNotEmpty
        ? _cloudLockedPeriods
        : (widget.accountingService.lockedPeriods.toList()..sort());

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgMarbleBlack,
        appBar: AppBar(
          backgroundColor: _cardSurface,
          title: Text(
            'شجرة الحسابات والتقارير والرقابة',
            style: GoogleFonts.cairo(color: _royalGold, fontWeight: FontWeight.bold, fontSize: 17),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _royalGold.withOpacity(0.6)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الملخص المالي الموحد (بالعملة الأساسية YER)',
                      style: GoogleFonts.cairo(color: _royalGold, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    _buildSummaryRow(
                      label: 'إجمالي رصيد المخزون (YER)',
                      value: '${totalInventoryYer.toStringAsFixed(0)} ر.ي',
                      color: Colors.white,
                    ),
                    const SizedBox(height: 6),
                    _buildSummaryRow(
                      label: 'المعادل بـ (${widget.selectedCurrency.code})',
                      value: '${convertedInventory.toStringAsFixed(2)} ${widget.selectedCurrency.symbol}',
                      color: _emeraldAccent,
                    ),
                    const SizedBox(height: 6),
                    _buildSummaryRow(
                      label: 'الفترات المالية المقفلة',
                      value: lockedPeriods.isEmpty
                          ? 'لا توجد فترات مقفلة'
                          : lockedPeriods.join('، '),
                      color: _royalGold,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'شجرة الحسابات (5 مستويات)',
                style: GoogleFonts.cairo(color: _royalGold, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildLevelChip(0, 'الكل'),
                    _buildLevelChip(1, 'المستوى 1'),
                    _buildLevelChip(2, 'المستوى 2'),
                    _buildLevelChip(3, 'المستوى 3'),
                    _buildLevelChip(4, 'المستوى 4'),
                    _buildLevelChip(5, 'المستوى 5'),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (filteredAccounts.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _cardSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Text(
                    'لا توجد حسابات مسجلة في هذا المستوى حالياً.',
                    style: GoogleFonts.cairo(color: Colors.white60),
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ...filteredAccounts.map((acc) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _cardSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: acc.allowsDirectPosting
                              ? _emeraldAccent.withOpacity(0.4)
                              : _royalGold.withOpacity(0.28),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: _bgMarbleBlack,
                            child: Text(
                              'L${acc.level}',
                              style: GoogleFonts.cairo(color: _royalGold, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${acc.code} — ${acc.name}',
                                  style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                Text(
                                  'النوع: ${_accountTypeArabic(acc.type)} | ${acc.allowsDirectPosting ? "يقبل الترحيل المباشر" : "حساب تجميعي"}',
                                  style: GoogleFonts.cairo(
                                    color: acc.allowsDirectPosting ? _emeraldAccent : Colors.white60,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )),
              const SizedBox(height: 18),
              Text(
                'سجل التدقيق والعمليات الرقابية (${logs.length})',
                style: GoogleFonts.cairo(color: _royalGold, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              if (logs.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _cardSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Text(
                    'لم تُسجّل حركات رقابية بعد في هذه الجلسة.',
                    style: GoogleFonts.cairo(color: Colors.white60),
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ...logs.map((log) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _cardSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${log.action} — ${log.entityType}',
                            style: GoogleFonts.cairo(color: _royalGold, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          Text(
                            log.details,
                            style: GoogleFonts.cairo(color: Colors.white, fontSize: 12),
                          ),
                          Text(
                            'بواسطة: ${log.actorName} (${log.actorRole.name})',
                            style: GoogleFonts.cairo(color: Colors.white54, fontSize: 11),
                          ),
                        ],
                      ),
                    )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLevelChip(int level, String label) {
    final selected = _selectedLevelFilter == level;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        selected: selected,
        selectedColor: _royalGold,
        backgroundColor: _cardSurface,
        label: Text(
          label,
          style: GoogleFonts.cairo(
            color: selected ? Colors.black : Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
        onSelected: (_) => setState(() => _selectedLevelFilter = level),
      ),
    );
  }

  Widget _buildSummaryRow({
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13)),
        Text(value, style: GoogleFonts.cairo(color: color, fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }
}
