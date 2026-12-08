import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/accounting_models.dart';
import '../../services/accounting_service.dart';
import '../../services/firestore_accounting_service.dart';

class JournalVoucherScreen extends StatefulWidget {
  final AccountingService accountingService;
  final FirestoreAccountingService? firestoreService;
  final String? companyId;
  final List<AccountNode> accounts;
  final Map<AppCurrency, double> exchangeRatesToYer;
  final UserRole currentRole;
  final String actorName;

  const JournalVoucherScreen({
    super.key,
    required this.accountingService,
    this.firestoreService,
    this.companyId,
    required this.accounts,
    required this.exchangeRatesToYer,
    required this.currentRole,
    required this.actorName,
  });

  @override
  State<JournalVoucherScreen> createState() => _JournalVoucherScreenState();
}

class _JournalVoucherScreenState extends State<JournalVoucherScreen> {
  static const Color _bgMarbleBlack = Color(0xFF0A0A0C);
  static const Color _cardSurface = Color(0xFF141418);
  static const Color _royalGold = Color(0xFFD4AF37);
  static const Color _emeraldAccent = Color(0xFF25D366);

  final TextEditingController _descController = TextEditingController();
  final TextEditingController _debitController = TextEditingController();
  final TextEditingController _creditController = TextEditingController();

  VoucherType _voucherType = VoucherType.journal;
  AppCurrency _selectedCurrency = AppCurrency.yer;
  String? _selectedAccountId;

  final List<JournalLine> _draftLines = [];
  final List<JournalEntry> _entries = [];

  List<AccountNode> get _postableAccounts =>
      widget.accounts.where((a) => a.allowsDirectPosting).toList();

  @override
  void initState() {
    super.initState();
    if (_postableAccounts.isNotEmpty) {
      _selectedAccountId = _postableAccounts.first.id;
    }
  }

  @override
  void dispose() {
    _descController.dispose();
    _debitController.dispose();
    _creditController.dispose();
    super.dispose();
  }

  void _syncLatestAuditToCloud() {
    final fs = widget.firestoreService;
    final cid = widget.companyId;
    if (fs != null && cid != null && widget.accountingService.auditLogs.isNotEmpty) {
      fs.saveAuditLog(cid, widget.accountingService.auditLogs.last).catchError((_) {});
    }
  }

  void _showSnack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: error ? Colors.red[800] : Colors.green[800],
      ),
    );
  }

  void _addLine() {
    if (_selectedAccountId == null) {
      return _showSnack('اختر حساباً يقبل الترحيل المباشر.', error: true);
    }
    final debit = double.tryParse(_debitController.text.trim()) ?? 0.0;
    final credit = double.tryParse(_creditController.text.trim()) ?? 0.0;

    if (debit <= 0 && credit <= 0) {
      return _showSnack('أدخل مبلغاً في المدين أو الدائن.', error: true);
    }
    if (debit > 0 && credit > 0) {
      return _showSnack('لا يمكن إدخال مدين ودائن معاً في نفس السطر.', error: true);
    }

    final acc = _postableAccounts.firstWhere((a) => a.id == _selectedAccountId);
    final rate = widget.exchangeRatesToYer[_selectedCurrency] ?? 1.0;

    setState(() {
      _draftLines.add(
        JournalLine(
          accountId: acc.id,
          accountName: '${acc.code} - ${acc.name}',
          debitForeign: debit,
          creditForeign: credit,
          currency: _selectedCurrency,
          exchangeRateToYer: rate,
        ),
      );
      _debitController.clear();
      _creditController.clear();
    });
  }

  void _saveAndPostEntry() {
    if (_draftLines.isEmpty) {
      return _showSnack('أضف سطراً واحداً على الأقل للقيد.', error: true);
    }

    final accountsMap = {for (final a in widget.accounts) a.id: a};
    final newEntry = JournalEntry(
      id: 'JRN-${DateTime.now().millisecondsSinceEpoch}',
      referenceNumber: 'REF-${_entries.length + 101}',
      date: DateTime.now(),
      voucherType: _voucherType,
      description: _descController.text.trim().isEmpty ? 'قيد محاسبي عام' : _descController.text.trim(),
      lines: List.from(_draftLines),
      status: EntryStatus.draft,
      createdBy: widget.actorName,
      createdAt: DateTime.now(),
    );

    final res = widget.accountingService.postJournalEntry(
      entry: newEntry,
      accountsById: accountsMap,
      actorId: 'USR-01',
      actorName: widget.actorName,
      actorRole: widget.currentRole,
    );

    if (!res.isSuccess || res.data == null) {
      return _showSnack(res.errorMessage ?? 'تعذر ترحيل القيد.', error: true);
    }

    final posted = res.data!;
    final fs = widget.firestoreService;
    final cid = widget.companyId;
    if (fs != null && cid != null) {
      fs.saveJournalEntry(cid, posted).catchError((_) {});
      _syncLatestAuditToCloud();
    }

    setState(() {
      _entries.insert(0, posted);
      _draftLines.clear();
      _descController.clear();
    });
    _showSnack('تم اعتماد وترحيل القيد ${posted.referenceNumber} بنجاح.');
  }

  void _attemptMutate(JournalEntry entry, String action) {
    final res = widget.accountingService.guardMutationOnEntry(
      entry: entry,
      requestedAction: action,
      actorId: 'USR-01',
      actorName: widget.actorName,
      actorRole: widget.currentRole,
    );
    if (!res.isSuccess) {
      _syncLatestAuditToCloud();
      _showSnack(res.errorMessage ?? 'الإجراء محظور على القيود المرحّلة.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalDebitYer = _draftLines.fold(0.0, (s, l) => s + l.debitYer);
    final totalCreditYer = _draftLines.fold(0.0, (s, l) => s + l.creditYer);
    final diffYer = totalDebitYer - totalCreditYer;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgMarbleBlack,
        appBar: AppBar(
          backgroundColor: _cardSurface,
          title: Text(
            'القيود والسندات اليومية',
            style: GoogleFonts.cairo(color: _royalGold, fontWeight: FontWeight.bold),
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
                  border: Border.all(color: _royalGold.withOpacity(0.55)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'إنشاء قيد مزدوج جديد',
                      style: GoogleFonts.cairo(color: _royalGold, fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<VoucherType>(
                      value: _voucherType,
                      dropdownColor: _cardSurface,
                      decoration: _inputStyle('نوع السند / القيد'),
                      items: const [
                        DropdownMenuItem(value: VoucherType.journal, child: Text('قيد يومية عام')),
                        DropdownMenuItem(value: VoucherType.receipt, child: Text('سند قبض')),
                        DropdownMenuItem(value: VoucherType.payment, child: Text('سند صرف')),
                      ],
                      onChanged: (v) => setState(() => _voucherType = v ?? VoucherType.journal),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _descController,
                      style: const TextStyle(color: Colors.white),
                      decoration: _inputStyle('البيان / شرح القيد'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _selectedAccountId,
                      dropdownColor: _cardSurface,
                      decoration: _inputStyle('الحساب (قابل للترحيل المباشر)'),
                      items: _postableAccounts
                          .map((a) => DropdownMenuItem(
                                value: a.id,
                                child: Text('${a.code} - ${a.name}', style: const TextStyle(color: Colors.white)),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedAccountId = v),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<AppCurrency>(
                      value: _selectedCurrency,
                      dropdownColor: _cardSurface,
                      decoration: _inputStyle('عملة السطر وسعر الصرف'),
                      items: AppCurrency.values
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(
                                  '${c.code} - ${c.arabicName} (سعر: ${widget.exchangeRatesToYer[c] ?? 1.0} ر.ي)',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedCurrency = v ?? AppCurrency.yer),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _debitController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: const TextStyle(color: Colors.white),
                            decoration: _inputStyle('مدين'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _creditController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: const TextStyle(color: Colors.white),
                            decoration: _inputStyle('دائن'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 54,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: _royalGold, width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.add_circle_outline, color: _royalGold, size: 24),
                        label: Text(
                          'إضافة سطر إلى القيد',
                          style: GoogleFonts.cairo(color: _royalGold, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        onPressed: _addLine,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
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
                      'أسطر القيد الحالية (${_draftLines.length})',
                      style: GoogleFonts.cairo(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    ..._draftLines.asMap().entries.map((e) {
                      final idx = e.key;
                      final l = e.value;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _bgMarbleBlack,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(l.accountName, style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold)),
                                  Text(
                                    'مدين: ${l.debitForeign} ${l.currency.code} | دائن: ${l.creditForeign} ${l.currency.code}',
                                    style: GoogleFonts.cairo(color: Colors.white70, fontSize: 12),
                                  ),
                                  Text(
                                    'بالريال اليمني: مدين ${l.debitYer.toStringAsFixed(2)} — دائن ${l.creditYer.toStringAsFixed(2)}',
                                    style: GoogleFonts.cairo(color: _royalGold, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                              onPressed: () => setState(() => _draftLines.removeAt(idx)),
                            ),
                          ],
                        ),
                      );
                    }),
                    const Divider(color: Colors.white24),
                    Text(
                      'إجمالي المدين (YER): ${totalDebitYer.toStringAsFixed(2)} ر.ي',
                      style: GoogleFonts.cairo(color: _emeraldAccent, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'إجمالي الدائن (YER): ${totalCreditYer.toStringAsFixed(2)} ر.ي',
                      style: GoogleFonts.cairo(color: _royalGold, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'الفرق: ${diffYer.abs().toStringAsFixed(2)} ر.ي ${diffYer.abs() < 0.0001 ? "(متوازن ✓)" : "(غير متوازن)"}',
                      style: GoogleFonts.cairo(
                        color: diffYer.abs() < 0.0001 ? _emeraldAccent : Colors.redAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 58,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _royalGold,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.verified_outlined, size: 26),
                        label: Text(
                          'اعتماد وترحيل القيد نهائياً',
                          style: GoogleFonts.cairo(fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                        onPressed: _saveAndPostEntry,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'القيود المرحلة (${_entries.length})',
                style: GoogleFonts.cairo(color: _royalGold, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              ..._entries.map((entry) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _cardSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _emeraldAccent.withOpacity(0.45)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.referenceNumber} — ${entry.description}',
                          style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        Text(
                          'الإجمالي: ${entry.totalDebitYer.toStringAsFixed(2)} ر.ي | الحالة: مرحّل (محمي)',
                          style: GoogleFonts.cairo(color: _emeraldAccent, fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white38)),
                                onPressed: () => _attemptMutate(entry, 'EDIT'),
                                child: Text('تعديل قيد مرحّل', style: GoogleFonts.cairo(color: Colors.white70, fontSize: 12)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.redAccent)),
                                onPressed: () => _attemptMutate(entry, 'DELETE'),
                                child: Text('حذف قيد مرحّل', style: GoogleFonts.cairo(color: Colors.redAccent, fontSize: 12)),
                              ),
                            ),
                          ],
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

  InputDecoration _inputStyle(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.cairo(color: Colors.white70),
      filled: true,
      fillColor: _bgMarbleBlack,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.white24),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _royalGold, width: 1.5),
      ),
    );
  }
}
