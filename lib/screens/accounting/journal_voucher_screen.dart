import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';
import 'package:salalahapp/services/firestore_accounting_service.dart';
import 'package:salalahapp/services/offline_outbox_service.dart';
import 'package:salalahapp/widgets/accounting/journal_line_editor.dart';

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

class _JournalVoucherScreenState extends State<JournalVoucherScreen> {
  static const Color _bgDark = Color(0xFF0A0A0C);
  static const Color _cardDark = Color(0xFF141419);
  static const Color _gold = Color(0xFFD4AF37);

  final _refController = TextEditingController();
  final _docRefController = TextEditingController();
  final _descController = TextEditingController();
  final OfflineOutboxService _outboxService = OfflineOutboxService();

  VoucherType _voucherType = VoucherType.journal;
  DateTime _entryDate = DateTime.now();
  bool _isSubmitting = false;

  List<JournalEntry> _entries = const [];
  StreamSubscription<List<JournalEntry>>? _entriesSub;
  final List<DraftLineController> _draftLines = [];

  List<AccountNode> get _postableAccounts => widget.accounts
      .where((a) => a.isActive && a.allowsDirectPosting)
      .toList();

  Map<String, AccountNode> get _accountsById => {
        for (final acc in widget.accounts) acc.id: acc,
      };

  bool get _isOwner => widget.currentRole == UserRole.owner;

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
      if (mounted) setState(() => _entries = list);
    });
    unawaited(
      _outboxService.initialize(
        onSyncEntry: (companyId, entry) async {
          final res = await widget.firestoreService.postAndPersistEntry(
            companyId: companyId,
            entry: entry,
            accountsById: _accountsById,
            actorId: widget.actorId,
            actorName: widget.actorName,
            actorRole: widget.currentRole,
          );
          if (!res.isSuccess) {
            throw Exception(res.errorMessage ?? 'تعذر مزامنة القيد.');
          }
        },
      ),
    );
  }

  @override
  void dispose() {
    _entriesSub?.cancel();
    unawaited(_outboxService.dispose());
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
    final secondAccId =
        _postableAccounts.length > 1 ? _postableAccounts[1].id : firstAccId;

    _draftLines.addAll([
      DraftLineController(
        accountId: firstAccId,
        currency: AppCurrency.yer,
        defaultRate: 1.0,
      ),
      DraftLineController(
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
        DraftLineController(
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

  double get _imbalanceYer => (_totalDebitYer - _totalCreditYer).abs();

  bool get _isBalanced => _imbalanceYer < 0.0001 && _totalDebitYer > 0;

  String _formatYer(double val) => '${val.toStringAsFixed(2)} ر.ي';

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
        content: Text(msg, style: GoogleFonts.cairo(color: Colors.white)),
        backgroundColor:
            isError ? const Color(0xFFB83232) : const Color(0xFF1F8A5B),
        behavior: SnackBarBehavior.floating,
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
          backgroundColor: _cardDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: _gold.withAlpha(90)),
          ),
          title: Text(
            title,
            style: GoogleFonts.cairo(
              color: _gold,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            body,
            style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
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
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                confirmLabel,
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
    return result == true;
  }

  Future<void> _syncNow() async {
    final count = await _outboxService.syncPendingEntries();
    if (!mounted) return;
    if (count > 0) {
      _showSnack('تمت مزامنة وترحيل $count قيد من الخزنة المشفّرة بنجاح.');
    } else {
      _showSnack('لا توجد قيود جاهزة للمزامنة حالياً.', isError: true);
    }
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

    if (!entry.isBalancedYer || !lines.every((l) => l.isValidLine)) {
      _showSnack('يرجى التأكد من توازن القيد وصحة مبالغ السطور.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    final isOnline = await _outboxService.checkIsOnline();

    if (!isOnline) {
      await _outboxService.enqueueEntry(
        companyId: widget.companyId,
        entry: entry,
      );
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _refController.clear();
      _docRefController.clear();
      _descController.clear();
      setState(_resetDraftLines);
      _showSnack(
        'تم حفظ القيد $refNum في الخزنة المشفّرة (بدون إنترنت) وسيُرحّل تلقائياً فور عودة الاتصال.',
      );
      return;
    }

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
    if (_isSubmitting || !_isOwner) return;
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
    if (_isSubmitting || !_isOwner) return;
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
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _cardDark,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            'القيود اليومية والرقابة المحاسبية',
            style: GoogleFonts.cairo(fontSize: 15.5, fontWeight: FontWeight.bold),
          ),
          actions: [
            if (_isOwner)
              TextButton.icon(
                onPressed: (_isSubmitting || isLocked) ? null : _lockCurrentPeriod,
                icon: Icon(
                  isLocked ? Icons.lock : Icons.lock_outline,
                  color: isLocked ? Colors.white38 : _gold,
                  size: 18,
                ),
                label: Text(
                  isLocked ? 'مقفلة $periodKey' : 'إقفال $periodKey',
                  style: GoogleFonts.cairo(
                    color: isLocked ? Colors.white38 : _gold,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            _buildOfflineStatusBanner(),
            _buildPeriodBanner(periodKey, isLocked),
            const SizedBox(height: 12),
            _buildVoucherHeaderCard(),
            const SizedBox(height: 12),
            JournalLinesCard(
              draftLines: _draftLines,
              postableAccounts: _postableAccounts,
              rateForCurrency: _rateForCurrency,
              onAddLine: _addLine,
              onRemoveLine: _removeLine,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 12),
            _buildBalanceSummaryCard(isLocked: isLocked),
            const SizedBox(height: 18),
            Text(
              'سجل القيود المحاسبية',
              style: GoogleFonts.cairo(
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

  Widget _buildOfflineStatusBanner() {
    return ValueListenableBuilder<bool>(
      valueListenable: _outboxService.isOnlineNotifier,
      builder: (context, isOnline, _) {
        return ValueListenableBuilder<int>(
          valueListenable: _outboxService.pendingCountNotifier,
          builder: (context, pendingCount, _) {
            if (isOnline && pendingCount == 0) return const SizedBox.shrink();
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: _gold.withAlpha(32),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _gold.withAlpha(140)),
              ),
              child: Row(
                children: [
                  Icon(
                    isOnline ? Icons.cloud_upload_outlined : Icons.wifi_off,
                    color: _gold,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      !isOnline
                          ? 'وضع عدم الاتصال نشط • القيود الجديدة تُحفظ مشفّرة محلياً ($pendingCount بانتظار المزامنة).'
                          : 'يوجد $pendingCount قيد محفوظ في الخزنة المشفّرة بانتظار الترحيل للسحابة.',
                      style: GoogleFonts.cairo(color: Colors.white, fontSize: 12),
                    ),
                  ),
                  if (isOnline && pendingCount > 0)
                    TextButton(
                      onPressed: _syncNow,
                      child: Text(
                        'مزامنة الآن',
                        style: GoogleFonts.cairo(
                          color: _gold,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPeriodBanner(String periodKey, bool isLocked) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isLocked
            ? const Color(0xFFB83232).withAlpha(46)
            : const Color(0xFF1F8A5B).withAlpha(40),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isLocked
              ? const Color(0xFFF87171).withAlpha(178)
              : const Color(0xFF4ADE80).withAlpha(153),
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
              style: GoogleFonts.cairo(color: Colors.white, fontSize: 12),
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
        color: _cardDark,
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
                  style: GoogleFonts.cairo(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'رقم المرجع (مثال: JV-1001)',
                    labelStyle: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _docRefController,
                  style: GoogleFonts.cairo(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'مستند داعم (اختياري)',
                    labelStyle: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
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
                  dropdownColor: const Color(0xFF1C1C24),
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'نوع القيد',
                    labelStyle: GoogleFonts.cairo(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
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
                style: OutlinedButton.styleFrom(
                  foregroundColor: _gold,
                  side: BorderSide(color: _gold.withAlpha(110)),
                ),
                icon: const Icon(Icons.calendar_today, size: 15),
                label: Text(
                  '${_entryDate.year}-${_entryDate.month.toString().padLeft(2, '0')}-${_entryDate.day.toString().padLeft(2, '0')}',
                  style: GoogleFonts.cairo(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _descController,
            style: GoogleFonts.cairo(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'بيان القيد المحاسبي',
              labelStyle: GoogleFonts.cairo(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceSummaryCard({required bool isLocked}) {
    final canPost = !_isSubmitting && !isLocked;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isBalanced
              ? const Color(0xFF4ADE80).withAlpha(128)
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
                style: GoogleFonts.cairo(
                  color: const Color(0xFF38BDF8),
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
              Text(
                'إجمالي الدائن: ${_formatYer(_totalCreditYer)}',
                style: GoogleFonts.cairo(
                  color: const Color(0xFF4ADE80),
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
          if (!_isBalanced && (_totalDebitYer > 0 || _totalCreditYer > 0)) ...[
            const SizedBox(height: 6),
            Text(
              'القيد غير متوازن • الفرق: ${_formatYer(_imbalanceYer)}',
              style: GoogleFonts.cairo(
                color: const Color(0xFFF87171),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: canPost ? _submitAndPostEntry : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.check_circle_outline),
              label: Text(
                isLocked
                    ? 'الفترة مقفلة — الترحيل متوقف'
                    : _isSubmitting
                        ? 'جاري الحفظ...'
                        : 'ترحيل واعتماد القيد المحاسبي',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryTile(JournalEntry entry) {
    final canReverse = entry.status == EntryStatus.posted && _isOwner;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _cardDark,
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
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_voucherLabel(entry.voucherType)} • ${_formatYer(entry.totalDebitYer)} • الحالة: ${_statusLabel(entry.status)}',
                  style: GoogleFonts.cairo(
                    color: _statusColor(entry.status),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          if (canReverse)
            TextButton(
              onPressed: _isSubmitting ? null : () => _reverseEntry(entry),
              child: Text(
                'قيد عكسي',
                style: GoogleFonts.cairo(
                  color: const Color(0xFFFBBF24),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
