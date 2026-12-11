import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';
import 'package:salalahapp/services/firestore_accounting_service.dart';
import 'package:salalahapp/services/offline_outbox_service.dart';
import 'package:salalahapp/widgets/accounting/journal_line_editor.dart';
import 'package:salalahapp/widgets/accounting/journal_voucher_widgets.dart';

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
    if (picked != null && mounted) setState(() => _entryDate = picked);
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
    if (refNum.isEmpty || desc.isEmpty) {
      _showSnack('يرجى إدخال رقم المرجع وبيان القيد.', isError: true);
      return;
    }
    if (widget.accountingService.isDateInLockedPeriod(_entryDate)) {
      final periodKey = widget.accountingService.formatPeriodKey(_entryDate);
      _showSnack('الفترة المالية ($periodKey) مقفلة.', isError: true);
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
    if (!await _outboxService.checkIsOnline()) {
      await _outboxService.enqueueEntry(
        companyId: widget.companyId,
        entry: entry,
      );
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _clearForm();
      _showSnack('تم حفظ القيد $refNum في الخزنة المشفّرة بدون إنترنت.');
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
    _clearForm();
    _showSnack('تم ترحيل القيد ${res.data?.referenceNumber ?? ''} بنجاح.');
  }

  void _clearForm() {
    _refController.clear();
    _docRefController.clear();
    _descController.clear();
    setState(_resetDraftLines);
  }

  Future<void> _reverseEntry(JournalEntry entry) async {
    if (_isSubmitting || !_isOwner) return;
    final confirmed = await _confirmAction(
      title: 'تأكيد إنشاء قيد عكسي',
      body: 'سيتم ترحيل قيد عكسي مستقل للقيد (${entry.referenceNumber}).',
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
      body: 'بعد إقفال الفترة ($periodKey) سيُمنع ترحيل أي قيود جديدة عليها.',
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
            VoucherOfflineBanner(
              outboxService: _outboxService,
              onSyncNow: _syncNow,
            ),
            VoucherPeriodBanner(periodKey: periodKey, isLocked: isLocked),
            const SizedBox(height: 12),
            VoucherHeaderCard(
              refController: _refController,
              docRefController: _docRefController,
              descController: _descController,
              voucherType: _voucherType,
              entryDate: _entryDate,
              voucherLabel: _voucherLabel,
              onVoucherTypeChanged: (v) => setState(() => _voucherType = v),
              onPickDate: _pickEntryDate,
            ),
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
            VoucherBalanceCard(
              totalDebitYer: _totalDebitYer,
              totalCreditYer: _totalCreditYer,
              imbalanceYer: _imbalanceYer,
              isBalanced: _isBalanced,
              isLocked: isLocked,
              isSubmitting: _isSubmitting,
              formatYer: _formatYer,
              onSubmit: _submitAndPostEntry,
            ),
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
            ..._entries.map(
              (entry) => VoucherEntryTile(
                entry: entry,
                canReverse: entry.status == EntryStatus.posted && _isOwner,
                isSubmitting: _isSubmitting,
                voucherLabel: _voucherLabel,
                formatYer: _formatYer,
                statusLabel: _statusLabel,
                statusColor: _statusColor,
                onReverse: () => _reverseEntry(entry),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
