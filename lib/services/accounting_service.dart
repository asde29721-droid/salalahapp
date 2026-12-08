import '../models/accounting_models.dart';

class AccountingResult<T> {
  final bool isSuccess;
  final T? data;
  final String? errorMessage;

  const AccountingResult._({
    required this.isSuccess,
    this.data,
    this.errorMessage,
  });

  factory AccountingResult.success(T data) {
    return AccountingResult._(isSuccess: true, data: data);
  }

  factory AccountingResult.failure(String errorMessage) {
    return AccountingResult._(isSuccess: false, errorMessage: errorMessage);
  }
}

class AccountingService {
  final List<AuditLogRecord> _auditLogs = [];
  final Set<String> _lockedPeriods = {}; // مثال للتنسيق: '2026-11'

  List<AuditLogRecord> get auditLogs => List.unmodifiable(_auditLogs);
  Set<String> get lockedPeriods => Set.unmodifiable(_lockedPeriods);

  String _formatPeriodKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month';
  }

  bool isDateInLockedPeriod(DateTime date) {
    return _lockedPeriods.contains(_formatPeriodKey(date));
  }

  void _recordAudit({
    required String actorId,
    required String actorName,
    required UserRole actorRole,
    required String action,
    required String entityType,
    required String entityId,
    required String details,
  }) {
    _auditLogs.add(
      AuditLogRecord(
        id: 'AUD-${DateTime.now().microsecondsSinceEpoch}',
        actorId: actorId,
        actorName: actorName,
        actorRole: actorRole,
        action: action,
        entityType: entityType,
        entityId: entityId,
        timestamp: DateTime.now(),
        details: details,
      ),
    );
  }

  /// إقفال فترة مالية (خاص بالمالك فقط)
  AccountingResult<String> lockPeriod({
    required int year,
    required int month,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) {
    if (actorRole != UserRole.owner) {
      return AccountingResult.failure('عذراً، إقفال الفترات المالية متاح لمالك النظام فقط.');
    }
    if (month < 1 || month > 12) {
      return AccountingResult.failure('شهر الفترة المالية غير صالح.');
    }
    final key = '$year-${month.toString().padLeft(2, '0')}';
    _lockedPeriods.add(key);

    _recordAudit(
      actorId: actorId,
      actorName: actorName,
      actorRole: actorRole,
      action: 'LOCK_PERIOD',
      entityType: 'ACCOUNTING_PERIOD',
      entityId: key,
      details: 'تم إقفال الفترة المالية $key ومنع الترحيل فيها.',
    );

    return AccountingResult.success(key);
  }

  /// التحقق من صحة القيد المحاسبي وترحيله
  AccountingResult<JournalEntry> postJournalEntry({
    required JournalEntry entry,
    required Map<String, AccountNode> accountsById,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) {
    if (actorRole != UserRole.owner && actorRole != UserRole.employee) {
      return AccountingResult.failure('صلاحية غير مصرح لها بترحيل القيود.');
    }

    if (entry.status == EntryStatus.posted || entry.status == EntryStatus.locked) {
      return AccountingResult.failure('هذا القيد مرحّل أو مقفل مسبقاً ولا يمكن إعادة ترحيله مباشرة.');
    }

    if (isDateInLockedPeriod(entry.date)) {
      return AccountingResult.failure('لا يمكن ترحيل القيد؛ الفترة المالية الخاصة بتاريخ القيد مقفلة.');
    }

    if (entry.lines.isEmpty) {
      return AccountingResult.failure('يجب أن يحتوي القيد المحاسبي على سطر واحد أو أكثر.');
    }

    for (final line in entry.lines) {
      if (line.debitForeign < 0 || line.creditForeign < 0) {
        return AccountingResult.failure('لا يُسمح بقيم سالبة في المدين أو الدائن.');
      }
      if (line.debitForeign > 0 && line.creditForeign > 0) {
        return AccountingResult.failure('لا يُسمح بوضع مبلغ مدين ودائن معاً في نفس السطر.');
      }
      if (line.debitForeign == 0 && line.creditForeign == 0) {
        return AccountingResult.failure('يوجد سطر في القيد بقيمة صفرية.');
      }
      if (line.exchangeRateToYer <= 0) {
        return AccountingResult.failure('سعر الصرف مقابل الريال اليمني يجب أن يكون أكبر من صفر.');
      }

      final account = accountsById[line.accountId];
      if (account == null) {
        return AccountingResult.failure('الحساب (${line.accountName}) غير موجود في شجرة الحسابات.');
      }
      if (!account.allowsDirectPosting) {
        return AccountingResult.failure('الحساب (${account.name}) حساب تجميعي ولا يقبل الترحيل المباشر.');
      }
    }

    if (!entry.isBalanced) {
      return AccountingResult.failure(
        'القيد غير متوازن بالعملة الأساسية (YER): المدين ${entry.totalDebitYer.toStringAsFixed(2)} والدائن ${entry.totalCreditYer.toStringAsFixed(2)}.',
      );
    }

    final postedEntry = JournalEntry(
      id: entry.id,
      referenceNumber: entry.referenceNumber,
      date: entry.date,
      voucherType: entry.voucherType,
      description: entry.description,
      lines: List.unmodifiable(entry.lines),
      status: EntryStatus.posted,
      createdBy: entry.createdBy,
      createdAt: entry.createdAt,
    );

    _recordAudit(
      actorId: actorId,
      actorName: actorName,
      actorRole: actorRole,
      action: 'POST_JOURNAL_ENTRY',
      entityType: 'JOURNAL_ENTRY',
      entityId: postedEntry.id,
      details: 'تم ترحيل القيد ${postedEntry.referenceNumber} بقيمة ${postedEntry.totalDebitYer.toStringAsFixed(2)} ر.ي.',
    );

    return AccountingResult.success(postedEntry);
  }

  /// منع الحذف أو التعديل المباشر على القيد المرحّل أو المقفل
  AccountingResult<bool> guardMutationOnEntry({
    required JournalEntry entry,
    required String requestedAction, // مثال: 'DELETE' أو 'EDIT'
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) {
    if (entry.status == EntryStatus.posted || entry.status == EntryStatus.locked) {
      _recordAudit(
        actorId: actorId,
        actorName: actorName,
        actorRole: actorRole,
        action: 'BLOCKED_$requestedAction',
        entityType: 'JOURNAL_ENTRY',
        entityId: entry.id,
        details: 'تم منع محاولة ($requestedAction) على القيد المرحّل/المقفل ${entry.referenceNumber}.',
      );
      return AccountingResult.failure(
        'لا يجوز تعديل أو حذف قيد مرحّل أو مقفل مباشرة؛ يجب إنشاء قيد عكسي/تصحيحي معتمد.',
      );
    }
    return AccountingResult.success(true);
  }

  /// احتساب المتوسط المرجح للتكلفة عند إضافة كمية مشتراة للمخزون
  AccountingResult<InventoryItem> applyPurchaseToInventory({
    required InventoryItem item,
    required double addedQuantity,
    required double unitCostForeign,
    required double exchangeRateToYer,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) {
    if (addedQuantity <= 0) {
      return AccountingResult.failure('الكمية المضافة يجب أن تكون أكبر من صفر.');
    }
    if (unitCostForeign < 0 || exchangeRateToYer <= 0) {
      return AccountingResult.failure('التكلفة أو سعر الصرف غير صالح.');
    }

    final unitCostYer = unitCostForeign * exchangeRateToYer;
    final currentValueYer = item.quantityOnHand * item.weightedAvgCostYer;
    final addedValueYer = addedQuantity * unitCostYer;
    final newQuantity = item.quantityOnHand + addedQuantity;
    final newAvgCostYer = newQuantity > 0 ? (currentValueYer + addedValueYer) / newQuantity : 0.0;

    final updatedItem = InventoryItem(
      id: item.id,
      sku: item.sku,
      name: item.name,
      unit: item.unit,
      quantityOnHand: newQuantity,
      weightedAvgCostYer: newAvgCostYer,
      salePriceYer: item.salePriceYer,
      preferredCurrency: item.preferredCurrency,
    );

    _recordAudit(
      actorId: actorId,
      actorName: actorName,
      actorRole: actorRole,
      action: 'INVENTORY_PURCHASE',
      entityType: 'INVENTORY_ITEM',
      entityId: item.id,
      details:
          'إضافة ${addedQuantity.toStringAsFixed(2)} ${item.unit} للصنف (${item.name})؛ المتوسط المرجح الجديد: ${newAvgCostYer.toStringAsFixed(2)} ر.ي.',
    );

    return AccountingResult.success(updatedItem);
  }
}
