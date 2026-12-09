import 'dart:async';
import 'package:flutter/material.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';
import 'package:salalahapp/services/firestore_accounting_service.dart';

class JournalVoucherScreen extends StatefulWidget {
  final AccountingService accountingService;
  final FirestoreAccountingService firestoreService;
  final String companyId;
  final List<AccountNode> accounts;
  final Map<AppCurrency, double> exchangeRatesToYer;
  final UserRole currentRole;
  final String actorName;
  final String actorId;

  const JournalVoucherScreen({
    super.key,
    required this.accountingService,
    required this.firestoreService,
    required this.companyId,
    required this.accounts,
    required this.exchangeRatesToYer,
    required this.currentRole,
    required this.actorName,
    this.actorId = 'owner-user',
  });

  @override
  State<JournalVoucherScreen> createState() => _JournalVoucherScreenState();
}

class _DraftLineController {
  String accountId;
  AppCurrency currency;
  final TextEditingController rateController;
  final TextEditingController debitController;
  final TextEditingController creditController;
  final TextEditingController memoController;

  _DraftLineController({
    required this.accountId,
    required this.currency,
    required double defaultRate,
  })  : rateController = TextEditingController(
          text: (currency == AppCurrency.yer ? 1.0 : defaultRate)
              .toStringAsFixed(2),
        ),
        debitController = TextEditingController(text: '0.00'),
        creditController = TextEditingController(text: '0.00'),
        memoController = TextEditingController();

  double get rate {
    if (currency == AppCurrency.yer) return 1.0;
    return double.tryParse(rateController.text.trim()) ?? 0.0;
  }

  double get debitForeign =>
      double.tryParse(debitController.text.trim()) ?? 0.0;
  double get creditForeign =>
      double.tryParse(creditController.text.trim()) ?? 0.0;
  double get debitYer => debitForeign * rate;
  double get creditYer => creditForeign * rate;

  void dispose() {
    rateController.dispose();
    debitController.dispose();
    creditController.dispose();
    memoController.dispose();
  }
}

class _JournalVoucherScreenState extends State<JournalVoucherScreen> {
  // الترتيب المعتمد للعملات الرئيسية: 1. الريال اليمني، 2. الريال السعودي، 3. الدولار الأمريكي
  static const List<AppCurrency> _orderedCurrencies = [
    AppCurrency.yer,
    AppCurrency.sar,
    AppCurrency.usd,
    AppCurrency.aed,
    AppCurrency.eur,
  ];

  final _refController = TextEditingController();
  final _docRefController = TextEditingController();
  final _descController = TextEditingController();

  VoucherType _voucherType = VoucherType.journal;
  DateTime _entryDate = DateTime.now();
  bool _isSubmitting = false;

  List<JournalEntry> _entries = const [];
  StreamSubscription<List<JournalEntry>>? _entriesSub;
  final List<_DraftLineController> _draftLines = [];

  List<AccountNode> get _postableAccounts => widget.accounts
      .where((a) => a.isActive && a.allowsDirectPosting)
      .toList();

  Map<String, AccountNode> get _accountsById => {
        for (final acc in widget.accounts) acc.id: acc,
      };

  double _rateForCurrency(AppCurrency currency) {
    if (currency == AppCurrency.yer) return 1.0;
    final raw = widget.exchangeRatesToYer[currency] ?? 1.0;
    return raw > 0 ? raw : 1.0;
  }

  @override
  void initState() {
    super.initState();
    _resetDraftLines();
    _entriesSub = widget.firestoreService
        .watchJournalEntries(widget.companyId)
        .listen((list) {
      if (mounted) {
        setState(() => _entries = list);
      }
    });
  }

  @override
  void dispose() {
    _entriesSub?.cancel();
    _refController.dispose();
    _docRefController.dispose();
    _descController.dispose();
    for (final line in _draftLines) {
      line.dispose();
    }
    super.dispose();
  }

  void _resetDraftLines() {
    for (final l in _draftLines) {
      l.dispose();
    }
    _draftLines.clear();

    final firstAccId =
        _postableAccounts.isNotEmpty ? _postableAccounts.first.id : '';
    final secondAccId = _postableAccounts.length > 1
        ? _postableAccounts[1].id
        : firstAccId;

    _draftLines.addAll([
      _DraftLineController(
        accountId: firstAccId,
        currency: AppCurrency.yer,
        defaultRate: 1.0,
      ),
      _DraftLineController(
        accountId: secondAccId,
        currency: AppCurrency.yer,
        defaultRate: 1.0,
      ),
    ]);
  }

  void _addLine() {
    final fallbackId =
        _postableAccounts.isNotEmpty ? _postableAccounts.first.id : '';
    setState(() {
      _draftLines.add(
        _DraftLineController(
          accountId: fallbackId,
          currency: AppCurrency.yer,
          defaultRate: 1.0,
        ),
      );
    });
  }

  void _removeLine(int index) {
    if (_draftLines.length <= 2) return;
    setState(() {
      final removed = _draftLines.removeAt(index);
      removed.dispose();
    });
  }

  double get _totalDebitYer =>
      _draftLines.fold(0.0, (sum, l) => sum + l.debitYer);

  double get _totalCreditYer =>
      _draftLines.fold(0.0, (sum, l) => sum + l.creditYer);

  bool get _isBalanced =>
      (_totalDebitYer - _totalCreditYer).abs() < 0.0001 && _totalDebitYer > 0;

  String _formatYer(double val) {
    return '${val.toStringAsFixed(2)} ر.ي';
  }

  String _statusLabel(EntryStatus status) {
    switch (status) {
      case EntryStatus.draft:
        return 'مسودة';
      case EntryStatus.posted:
        return 'مرحّل';
      case EntryStatus.locked:
        return 'مقفل';
      case EntryStatus.reversed:
        return 'معكوس';
    }
  }

  Color _statusColor(EntryStatus status) {
    switch (status) {
      case EntryStatus.posted:
        return const Color(0xFF4ADE80);
      case EntryStatus.locked:
        return const Color(0xFF38BDF8);
      case EntryStatus.reversed:
        return const Color(0xFFFBBF24);
      case EntryStatus.draft:
        return Colors.white70;
    }
  }

  String _voucherLabel(VoucherType type) {
    switch (type) {
      case VoucherType.journal:
        return 'قيد يومية عام';
      case VoucherType.receipt:
        return 'سند قبض';
      case VoucherType.payment:
        return 'سند صرف';
      case VoucherType.inventoryPurchase:
        return 'قيد شراء مخزني';
      case VoucherType.inventorySale:
        return 'قيد بيع / صرف مخزني';
      case VoucherType.reversal:
        return 'قيد عكسي';
      case VoucherType.fxAdjustment:
        return 'تسوية فروقات صرف';
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            isError ? const Color(0xFFB83232) : const Color(0xFF1F8A5B),
      ),
    );
  }

  Future<void> _pickEntryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _entryDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _entryDate = picked);
    }
  }

  Future<bool> _confirmAction({
    required String title,
    required String body,
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF151E28),
          title: Text(
            title,
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
          content: Text(
            body,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC89D3C),
                foregroundColor: const Color(0xFF0E141B),
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        ),
      ),
    );
    return result == true;
  }

  Future<void> _submitAndPostEntry() async {
    if (_isSubmitting) return;
    final refNum = _refController.text.trim();
    final desc = _descController.text.trim();

    if (refNum.isEmpty) {
      _showSnack('يرجى إدخال رقم مرجع للقيد.', isError: true);
      return;
    }
    if (desc.isEmpty) {
      _showSnack('يرجى كتابة بيان/شرح واضح للقيد.', isError: true);
      return;
    }
    if (widget.accountingService.isDateInLockedPeriod(_entryDate)) {
      final periodKey = widget.accountingService.formatPeriodKey(_entryDate);
      _showSnack(
        'الفترة المالية ($periodKey) مقفلة ولا يُسمح بترحيل قيود جديدة فيها.',
        isError: true,
      );
      return;
    }

    final lines = _draftLines.map((d) {
      final acc = _accountsById[d.accountId];
      return JournalLine(
        accountId: d.accountId,
        accountName: acc?.name ?? '',
        debitForeign: d.debitForeign,
        creditForeign: d.creditForeign,
        currency: d.currency,
        exchangeRateToYer: d.rate,
        lineMemo: d.memoController.text.trim().isEmpty
            ? null
            : d.memoController.text.trim(),
      );
    }).toList();

    final entry = JournalEntry(
      id: 'JV-${DateTime.now().microsecondsSinceEpoch}',
      referenceNumber: refNum,
      date: _entryDate,
      voucherType: _voucherType,
      description: desc,
      documentRef: _docRefController.text.trim().isEmpty
          ? null
          : _docRefController.text.trim(),
      lines: lines,
      status: EntryStatus.draft,
      createdBy: widget.actorName,
      createdAt: DateTime.now(),
    );

    setState(() => _isSubmitting = true);
    final res = await widget.firestoreService.postAndPersistEntry(
      companyId: widget.companyId,
      entry: entry,
      accountsById: _accountsById,
      actorId: widget.actorId,
      actorName: widget.actorName,
      actorRole: widget.currentRole,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!res.isSuccess) {
      _showSnack(res.errorMessage ?? 'تعذر ترحيل القيد.', isError: true);
      return;
    }

    _refController.clear();
    _docRefController.clear();
    _descController.clear();
    setState(_resetDraftLines);
    _showSnack(
      'تم ترحيل القيد ${res.data?.referenceNumber ?? ''} واعتماده بنجاح.',
    );
  }

  Future<void> _reverseEntry(JournalEntry entry) async {
    if (_isSubmitting) return;
    final confirmed = await _confirmAction(
      title: 'تأكيد إنشاء قيد عكسي',
      body:
          'سيتم ترحيل قيد عكسي مستقل للقيد (${entry.referenceNumber}) دون حذف القيد الأصلي حفاظاً على مسار التدقيق.',
      confirmLabel: 'اعتماد القيد العكسي',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isSubmitting = true);
    final res = await widget.firestoreService.reverseAndPersistEntry(
      companyId: widget.companyId,
      originalEntry: entry,
      reversalDate: DateTime.now(),
      reversalReference: 'REV-${entry.referenceNumber}',
      accountsById: _accountsById,
      actorId: widget.actorId,
      actorName: widget.actorName,
      actorRole: widget.currentRole,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!res.isSuccess) {
      _showSnack(res.errorMessage ?? 'تعذر عكس القيد.', isError: true);
      return;
    }
    _showSnack('تم إنشاء وترحيل القيد العكسي للقيد ${entry.referenceNumber}.');
  }

  Future<void> _lockCurrentPeriod() async {
    if (_isSubmitting) return;
    final periodKey = widget.accountingService.formatPeriodKey(_entryDate);
    final confirmed = await _confirmAction(
      title: 'تأكيد إقفال الفترة المالية ($periodKey)',
      body:
          'بعد إقفال الفترة ($periodKey) سيُمنع ترحيل أي قيود جديدة عليها لضمان سلامة الختام المالي.',
      confirmLabel: 'إقفال الفترة',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isSubmitting = true);
    final res = await widget.firestoreService.lockPeriodAndPersist(
      companyId: widget.companyId,
      year: _entryDate.year,
      month: _entryDate.month,
      actorId: widget.actorId,
      actorName: widget.actorName,
      actorRole: widget.currentRole,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!res.isSuccess) {
      _showSnack(res.errorMessage ?? 'تعذر إقفال الفترة.', isError: true);
      return;
    }
    _showSnack('تم إقفال الفترة المالية ${res.data} ومنع الترحيل فيها.');
  }

  @override
  Widget build(BuildContext context) {
    final periodKey = widget.accountingService.formatPeriodKey(_entryDate);
    final isLocked = widget.accountingService.isDateInLockedPeriod(_entryDate);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E141B),
        appBar: AppBar(
          backgroundColor: const Color(0xFF151E28),
          foregroundColor: Colors.white,
          title: const Text(
            'القيود اليومية والرقابة المحاسبية',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          actions: [
            TextButton.icon(
              onPressed: (_isSubmitting || isLocked) ? null : _lockCurrentPeriod,
              icon: Icon(
                isLocked ? Icons.lock : Icons.lock_outline,
                color: isLocked ? Colors.white38 : const Color(0xFFE5BE63),
              ),
              label: Text(
                isLocked ? 'مقفلة $periodKey' : 'إقفال $periodKey',
                style: TextStyle(
                  color: isLocked ? Colors.white38 : const Color(0xFFE5BE63),
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            _buildPeriodBanner(periodKey, isLocked),
            const SizedBox(height: 12),
            _buildVoucherHeaderCard(),
            const SizedBox(height: 12),
            _buildLinesCard(),
            const SizedBox(height: 12),
            _buildBalanceSummaryCard(isLocked: isLocked),
            const SizedBox(height: 18),
            const Text(
              'سجل القيود المحاسبية',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ..._entries.map(_buildEntryTile),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodBanner(String periodKey, bool isLocked) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isLocked
            ? const Color(0xFFB83232).withOpacity(0.18)
            : const Color(0xFF1F8A5B).withOpacity(0.16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isLocked
              ? const Color(0xFFF87171).withOpacity(0.7)
              : const Color(0xFF4ADE80).withOpacity(0.6),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isLocked ? Icons.lock : Icons.lock_open,
            color: isLocked ? const Color(0xFFF87171) : const Color(0xFF4ADE80),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isLocked
                  ? 'الفترة المالية ($periodKey) مقفلة — القيود المرحّلة محمية ولا يمكن ترحيل قيود جديدة فيها.'
                  : 'الفترة المالية ($periodKey) مفتوحة للترحيل وفق القيد المزدوج ومسار التدقيق.',
              style: const TextStyle(color: Colors.white, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _refController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'رقم المرجع (مثال: JV-1001)',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _docRefController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'مستند داعم (اختياري)',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<VoucherType>(
                  value: _voucherType,
                  dropdownColor: const Color(0xFF1D2937),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'نوع القيد',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                  items: VoucherType.values
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(_voucherLabel(t)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _voucherType = v);
                  },
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: _pickEntryDate,
                icon: const Icon(Icons.calendar_today, size: 16),
                label: Text(
                  '${_entryDate.year}-${_entryDate.month.toString().padLeft(2, '0')}-${_entryDate.day.toString().padLeft(2, '0')}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _descController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'بيان القيد المحاسبي',
              labelStyle: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinesCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'أطراف القيد المزدوج',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton.icon(
                onPressed: _addLine,
                icon: const Icon(Icons.add, color: Color(0xFFE5BE63)),
                label: const Text(
                  'إضافة سطر',
                  style: TextStyle(color: Color(0xFFE5BE63)),
                ),
              ),
            ],
          ),
          ...List.generate(_draftLines.length, (i) {
            final line = _draftLines[i];
            return Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF101720),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          value:
                              line.accountId.isEmpty ? null : line.accountId,
                          dropdownColor: const Color(0xFF1D2937),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'الحساب',
                            labelStyle: TextStyle(color: Colors.white70),
                          ),
                          items: _postableAccounts
                              .map(
                                (a) => DropdownMenuItem(
                                  value: a.id,
                                  child: Text('${a.code} - ${a.name}'),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => line.accountId = val);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<AppCurrency>(
                          value: line.currency,
                          dropdownColor: const Color(0xFF1D2937),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'العملة',
                            labelStyle: TextStyle(color: Colors.white70),
                          ),
                          items: _orderedCurrencies
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.code),
                                ),
                              )
                              .toList(),
                          onChanged: (c) {
                            if (c != null) {
                              setState(() {
                                line.currency = c;
                                line.rateController.text =
                                    _rateForCurrency(c).toStringAsFixed(2);
                              });
                            }
                          },
                        ),
                      ),
                      if (_draftLines.length > 2)
                        IconButton(
                          onPressed: () => _removeLine(i),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: line.debitController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: const TextStyle(color: Colors.white),
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'مدين',
                            labelStyle: TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: line.creditController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: const TextStyle(color: Colors.white),
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'دائن',
                            labelStyle: TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: line.rateController,
                          enabled: line.currency != AppCurrency.yer,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: TextStyle(
                            color: line.currency == AppCurrency.yer
                                ? Colors.white54
                                : Colors.white,
                          ),
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'سعر الصرف (ر.ي)',
                            labelStyle: TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildBalanceSummaryCard({required bool isLocked}) {
    final canPost = !_isSubmitting && !isLocked;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isBalanced
              ? const Color(0xFF4ADE80).withOpacity(0.5)
              : Colors.white12,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'إجمالي المدين: ${_formatYer(_totalDebitYer)}',
                style: const TextStyle(
                  color: Color(0xFF38BDF8),
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'إجمالي الدائن: ${_formatYer(_totalCreditYer)}',
                style: const TextStyle(
                  color: Color(0xFF4ADE80),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: canPost ? _submitAndPostEntry : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC89D3C),
                foregroundColor: const Color(0xFF0E141B),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              icon: const Icon(Icons.check_circle_outline),
              label: Text(
                isLocked
                    ? 'الفترة مقفلة — الترحيل متوقف'
                    : _isSubmitting
                        ? 'جاري الترحيل...'
                        : 'ترحيل واعتماد القيد المحاسبي',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryTile(JournalEntry entry) {
    final canReverse = entry.status == EntryStatus.posted &&
        widget.currentRole == UserRole.owner;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entry.referenceNumber} • ${entry.description}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_voucherLabel(entry.voucherType)} • ${_formatYer(entry.totalDebitYer)} • الحالة: ${_statusLabel(entry.status)}',
                  style: TextStyle(
                    color: _statusColor(entry.status),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (canReverse)
            TextButton(
              onPressed: _isSubmitting ? null : () => _reverseEntry(entry),
              child: const Text(
                'قيد عكسي',
                style: TextStyle(color: Color(0xFFFBBF24)),
              ),
            ),
        ],
      ),
    );
  }
}
