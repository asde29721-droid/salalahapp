import 'package:salalahapp/core/financial_core.dart';
import 'package:salalahapp/models/accounting_models.dart';

class AccountBalanceSummary {
  final AccountNode account;
  final double debitTotalYer;
  final double creditTotalYer;
  final double netBalanceYer;
  final bool isRollup;

  const AccountBalanceSummary({
    required this.account,
    required this.debitTotalYer,
    required this.creditTotalYer,
    required this.netBalanceYer,
    this.isRollup = false,
  });
}

class AuditChainVerificationResult {
  final bool isValid;
  final int checkedRecords;
  final String? brokenRecordId;
  final String? reason;

  const AuditChainVerificationResult({
    required this.isValid,
    required this.checkedRecords,
    this.brokenRecordId,
    this.reason,
  });
}

class FinancialSnapshot {
  final List<AccountBalanceSummary> accountBalances;
  final double totalAssetsYer;
  final double totalLiabilitiesYer;
  final double totalEquityYer;
  final double totalRevenueYer;
  final double totalExpensesYer;
  final double netIncomeYer;
  final double trialBalanceDebitYer;
  final double trialBalanceCreditYer;
  final DateTime? periodStart;
  final DateTime? periodEnd;

  const FinancialSnapshot({
    required this.accountBalances,
    required this.totalAssetsYer,
    required this.totalLiabilitiesYer,
    required this.totalEquityYer,
    required this.totalRevenueYer,
    required this.totalExpensesYer,
    required this.netIncomeYer,
    required this.trialBalanceDebitYer,
    required this.trialBalanceCreditYer,
    this.periodStart,
    this.periodEnd,
  });

  bool get isTrialBalanceBalanced => FinancialMath.isBalanced(
        trialBalanceDebitYer,
        trialBalanceCreditYer,
        tolerance: FinancialMath.trialBalanceTolerance,
      );

  double get accountingEquationDifferenceYer => FinancialMath.roundMoney(
        (totalAssetsYer - (totalLiabilitiesYer + totalEquityYer)).abs(),
      );

  bool get isAccountingEquationBalanced => FinancialMath.isBalanced(
        totalAssetsYer,
        totalLiabilitiesYer + totalEquityYer,
        tolerance: FinancialMath.trialBalanceTolerance,
      );
}

class AccountingService {
  final List<AuditLogRecord> _auditLogs = [];
  final Set<String> _lockedPeriods = {};

  List<AuditLogRecord> get auditLogs => List.unmodifiable(_auditLogs);
  Set<String> get lockedPeriods => Set.unmodifiable(_lockedPeriods);

  void hydrateState({
    Iterable<String>? lockedPeriods,
    Iterable<AuditLogRecord>? auditLogs,
  }) {
    if (lockedPeriods != null) {
      _lockedPeriods
        ..clear()
        ..addAll(lockedPeriods);
    }
    if (auditLogs != null) {
      _auditLogs
        ..clear()
        ..addAll(auditLogs);
    }
  }

  String formatPeriodKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month';
  }

  bool isDateInLockedPeriod(DateTime date) {
    return _lockedPeriods.contains(formatPeriodKey(date));
  }

  String _computeLegacyHash({
    required String previousHash,
    required String id,
    required String action,
    required String entityId,
    required String details,
  }) {
    final payload = '$previousHash|$id|$action|$entityId|$details';
    var hash = 2166136261;
    for (final codeUnit in payload.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 16777619) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  /// تسجيل حدث تدقيق جديد محمي ببصمة SHA-256 متسلسلة
  AuditLogRecord recordAuditEvent({
    required String actorId,
    required String actorName,
    required UserRole actorRole,
    required String action,
    required String entityType,
    required String entityId,
    required String details,
  }) {
    final id = MonotonicIdGenerator.next('AUD');
    final timestamp = DateTime.now().toUtc();
    final prevHash = _auditLogs.isNotEmpty
        ? (_auditLogs.last.entryHash ?? AuditCrypto.genesisHash)
        : AuditCrypto.genesisHash;

    final entryHash = AuditCrypto.computeAuditEntryHash(
      previousHash: prevHash,
      id: id,
      timestamp: timestamp,
      actorId: actorId,
      action: action,
      entityType: entityType,
      entityId: entityId,
      details: details,
    );

    final record = AuditLogRecord(
      id: id,
      actorId: actorId,
      actorName: actorName,
      actorRole: actorRole,
      action: action,
      entityType: entityType,
      entityId: entityId,
      timestamp: timestamp,
      details: details,
      previousHash: prevHash,
      entryHash: entryHash,
    );

    _auditLogs.add(record);
    return record;
  }

  /// فحص سلامة سلسلة التدقيق بالكامل وكشف أي تعديل أو حذف غير مصرح به
  AuditChainVerificationResult verifyAuditChain({
    List<AuditLogRecord>? logs,
  }) {
    final target = logs ?? _auditLogs;
    if (target.isEmpty) {
      return const AuditChainVerificationResult(
        isValid: true,
        checkedRecords: 0,
      );
    }

    var expectedPrev = AuditCrypto.genesisHash;
    for (var i = 0; i < target.length; i++) {
      final record = target[i];
      final prev = record.previousHash ?? '';
      final hash = record.entryHash ?? '';

      if (prev.isEmpty || hash.isEmpty) {
        return AuditChainVerificationResult(
          isValid: false,
          checkedRecords: i,
          brokenRecordId: record.id,
          reason:
              'سجل التدقيق (${record.id}) يفتقد بصمة التجزئة أو الرابط السابق.',
        );
      }

      if (prev != expectedPrev) {
        return AuditChainVerificationResult(
          isValid: false,
          checkedRecords: i,
          brokenRecordId: record.id,
          reason: 'انقطاع في تسلسل سلسلة التدقيق عند السجل (${record.id}).',
        );
      }

      final String recomputed;
      if (hash.length == 64) {
        recomputed = AuditCrypto.computeAuditEntryHash(
          previousHash: prev,
          id: record.id,
          timestamp: record.timestamp,
          actorId: record.actorId,
          action: record.action,
          entityType: record.entityType,
          entityId: record.entityId,
          details: record.details,
        );
      } else {
        recomputed = _computeLegacyHash(
          previousHash: prev,
          id: record.id,
          action: record.action,
          entityId: record.entityId,
          details: record.details,
        );
      }

      if (recomputed != hash) {
        return AuditChainVerificationResult(
          isValid: false,
          checkedRecords: i,
          brokenRecordId: record.id,
          reason:
              'عدم تطابق البصمة التشفيرية عند السجل (${record.id})؛ يُشتبه في تعديل البيانات.',
        );
      }

      expectedPrev = hash;
    }

    return AuditChainVerificationResult(
      isValid: true,
      checkedRecords: target.length,
    );
  }

  AccountingResult<String> lockPeriod({
    required int year,
    required int month,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) {
    if (actorRole != UserRole.owner) {
      return AccountingResult.failure(
        'عذراً، إقفال الفترات المالية متاح لمالك النظام فقط.',
        errorCode: 'UNAUTHORIZED_OWNER_ONLY',
      );
    }
    if (year < 2000 || year > 2100 || month < 1 || month > 12) {
      return AccountingResult.failure(
        'الفترة المالية المحددة غير صالحة.',
        errorCode: 'INVALID_PERIOD',
      );
    }
    final key = '$year-${month.toString().padLeft(2, '0')}';
    if (_lockedPeriods.contains(key)) {
      return AccountingResult.failure(
        'الفترة المالية $key مقفلة مسبقاً.',
        errorCode: 'PERIOD_ALREADY_LOCKED',
      );
    }

    _lockedPeriods.add(key);

    recordAuditEvent(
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

  AccountingResult<JournalEntry> postJournalEntry({
    required JournalEntry entry,
    required Map<String, AccountNode> accountsById,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) {
    if (actorRole != UserRole.owner && actorRole != UserRole.employee) {
      return AccountingResult.failure(
        'صلاحية غير مصرح لها بترحيل القيود.',
        errorCode: 'UNAUTHORIZED_POST',
      );
    }

    if (entry.status == EntryStatus.posted ||
        entry.status == EntryStatus.locked ||
        entry.status == EntryStatus.reversed) {
      return AccountingResult.failure(
        'هذا القيد مرحّل أو مقفل أو معكوس مسبقاً ولا يمكن إعادة ترحيله مباشرة.',
        errorCode: 'ENTRY_ALREADY_FINALIZED',
      );
    }

    if (isDateInLockedPeriod(entry.date)) {
      return AccountingResult.failure(
        'لا يمكن ترحيل القيد؛ الفترة المالية الخاصة بتاريخ القيد مقفلة.',
        errorCode: 'PERIOD_LOCKED',
      );
    }

    if (entry.lines.length < 2) {
      return AccountingResult.failure(
        'القيد المزدوج يتطلب سطرين على الأقل (طرف مدين وطرف دائن).',
        errorCode: 'INSUFFICIENT_LINES',
      );
    }

    var hasDebit = false;
    var hasCredit = false;
    final sanitizedLines = <JournalLine>[];

    for (final line in entry.lines) {
      if (!FinancialMath.isFiniteNonNegative(line.debitForeign) ||
          !FinancialMath.isFiniteNonNegative(line.creditForeign)) {
        return AccountingResult.failure(
          'لا يُسمح بقيم سالبة أو غير صالحة في المدين أو الدائن.',
          errorCode: 'INVALID_LINE_AMOUNT',
        );
      }
      if (line.debitForeign > 0 && line.creditForeign > 0) {
        return AccountingResult.failure(
          'لا يُسمح بوضع مبلغ مدين ودائن معاً في نفس السطر.',
          errorCode: 'DUAL_SIDED_LINE',
        );
      }
      if (FinancialMath.isZero(line.debitForeign) &&
          FinancialMath.isZero(line.creditForeign)) {
        return AccountingResult.failure(
          'يوجد سطر في القيد بقيمة صفرية.',
          errorCode: 'ZERO_VALUE_LINE',
        );
      }
      if (!FinancialMath.isFinitePositive(line.exchangeRateToYer)) {
        return AccountingResult.failure(
          'سعر الصرف مقابل الريال اليمني يجب أن يكون رقماً موجباً أكبر من صفر.',
          errorCode: 'INVALID_FX_RATE',
        );
      }

      if (line.debitForeign > 0) hasDebit = true;
      if (line.creditForeign > 0) hasCredit = true;

      final account = accountsById[line.accountId];
      if (account == null) {
        return AccountingResult.failure(
          'الحساب (${line.accountName}) غير موجود في شجرة الحسابات.',
          errorCode: 'ACCOUNT_NOT_FOUND',
        );
      }
      if (!account.isActive) {
        return AccountingResult.failure(
          'الحساب (${account.name}) غير نشط/موقوف.',
          errorCode: 'ACCOUNT_INACTIVE',
        );
      }
      if (!account.allowsDirectPosting) {
        return AccountingResult.failure(
          'الحساب (${account.name}) حساب تجميعي ولا يقبل الترحيل المباشر.',
          errorCode: 'ACCOUNT_NOT_POSTABLE',
        );
      }

      sanitizedLines.add(
        line.copyWith(
          accountName: account.name,
          debitForeign: FinancialMath.roundMoney(line.debitForeign),
          creditForeign: FinancialMath.roundMoney(line.creditForeign),
          exchangeRateToYer: FinancialMath.roundRate(line.exchangeRateToYer),
        ),
      );
    }

    if (!hasDebit || !hasCredit) {
      return AccountingResult.failure(
        'يجب أن يحتوي القيد على طرف مدين واحد على الأقل وطرف دائن واحد على الأقل.',
        errorCode: 'MISSING_DOUBLE_ENTRY_SIDE',
      );
    }

    final resolvedId = entry.id.trim().isNotEmpty
        ? entry.id.trim()
        : MonotonicIdGenerator.next('JE');
    final resolvedRef = entry.referenceNumber.trim().isNotEmpty
        ? entry.referenceNumber.trim()
        : resolvedId;

    final candidateEntry = entry.copyWith(
      id: resolvedId,
      referenceNumber: resolvedRef,
      lines: List.unmodifiable(sanitizedLines),
    );

    if (!candidateEntry.isBalancedYer) {
      return AccountingResult.failure(
        'القيد غير متوازن بالعملة الأساسية (YER): المدين ${candidateEntry.totalDebitYer.toStringAsFixed(2)} والدائن ${candidateEntry.totalCreditYer.toStringAsFixed(2)}.',
        errorCode: 'UNBALANCED_ENTRY',
      );
    }

    final postedEntry = candidateEntry.copyWith(
      status: EntryStatus.posted,
      postedBy: actorName,
      postedAt: DateTime.now().toUtc(),
    );

    recordAuditEvent(
      actorId: actorId,
      actorName: actorName,
      actorRole: actorRole,
      action: 'POST_JOURNAL_ENTRY',
      entityType: 'JOURNAL_ENTRY',
      entityId: postedEntry.id,
      details:
          'تم ترحيل القيد ${postedEntry.referenceNumber} بقيمة ${postedEntry.totalDebitYer.toStringAsFixed(2)} ر.ي.',
    );

    return AccountingResult.success(postedEntry);
  }

  AccountingResult<(JournalEntry reversalEntry, JournalEntry originalReversed)>
      createReversalEntry({
    required JournalEntry originalEntry,
    required DateTime reversalDate,
    required String reversalReference,
    required Map<String, AccountNode> accountsById,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) {
    if (actorRole != UserRole.owner) {
      return AccountingResult.failure(
        'إنشاء القيود العكسية متاح لمالك النظام فقط.',
        errorCode: 'UNAUTHORIZED_OWNER_ONLY',
      );
    }
    if (originalEntry.status != EntryStatus.posted) {
      return AccountingResult.failure(
        'يمكن عكس القيود المرحّلة فقط وغير المقفلة أو المعكوسة.',
        errorCode: 'INVALID_REVERSAL_STATUS',
      );
    }
    if (isDateInLockedPeriod(reversalDate)) {
      return AccountingResult.failure(
        'لا يمكن تسجيل القيد العكسي في فترة مالية مقفلة.',
        errorCode: 'PERIOD_LOCKED',
      );
    }

    final reversedLines = originalEntry.lines
        .map(
          (l) => JournalLine(
            accountId: l.accountId,
            accountName: l.accountName,
            debitForeign: l.creditForeign,
            creditForeign: l.debitForeign,
            currency: l.currency,
            exchangeRateToYer: l.exchangeRateToYer,
            lineMemo: 'عكس القيد ${originalEntry.referenceNumber}',
            costCenterId: l.costCenterId,
          ),
        )
        .toList();

    final reversalDraft = JournalEntry(
      id: MonotonicIdGenerator.next('REV'),
      referenceNumber: reversalReference,
      date: reversalDate,
      voucherType: VoucherType.reversal,
      description:
          'قيد عكسي للقيد رقم ${originalEntry.referenceNumber} (${originalEntry.description})',
      documentRef: originalEntry.referenceNumber,
      lines: reversedLines,
      status: EntryStatus.draft,
      createdBy: actorName,
      createdAt: DateTime.now().toUtc(),
      reversalOfEntryId: originalEntry.id,
    );

    final postRes = postJournalEntry(
      entry: reversalDraft,
      accountsById: accountsById,
      actorId: actorId,
      actorName: actorName,
      actorRole: actorRole,
    );

    if (!postRes.isSuccess || postRes.data == null) {
      return AccountingResult.failure(
        postRes.errorMessage ?? 'تعذر ترحيل القيد العكسي.',
        errorCode: postRes.errorCode ?? 'REVERSAL_POST_FAILED',
      );
    }

    final postedReversal = postRes.data!;
    final updatedOriginal = originalEntry.copyWith(
      status: EntryStatus.reversed,
      reversedByEntryId: postedReversal.id,
    );

    recordAuditEvent(
      actorId: actorId,
      actorName: actorName,
      actorRole: actorRole,
      action: 'REVERSE_JOURNAL_ENTRY',
      entityType: 'JOURNAL_ENTRY',
      entityId: originalEntry.id,
      details:
          'تم عكس القيد ${originalEntry.referenceNumber} بالقيد العكسي ${postedReversal.referenceNumber}.',
    );

    return AccountingResult.success((postedReversal, updatedOriginal));
  }

  AccountingResult<bool> guardMutationOnEntry({
    required JournalEntry entry,
    required String requestedAction,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) {
    if (entry.status == EntryStatus.posted ||
        entry.status == EntryStatus.locked ||
        entry.status == EntryStatus.reversed) {
      recordAuditEvent(
        actorId: actorId,
        actorName: actorName,
        actorRole: actorRole,
        action: 'BLOCKED_$requestedAction',
        entityType: 'JOURNAL_ENTRY',
        entityId: entry.id,
        details:
            'تم منع محاولة ($requestedAction) على القيد (${entry.status.name}) ${entry.referenceNumber}.',
      );
      return AccountingResult.failure(
        'لا يجوز تعديل أو حذف قيد مرحّل أو مقفل أو معكوس مباشرة؛ استخدم القيد العكسي المعتمد.',
        errorCode: 'IMMUTABLE_ENTRY',
      );
    }
    return AccountingResult.success(true);
  }

  AccountingResult<InventoryItem> applyPurchaseToInventory({
    required InventoryItem item,
    required double addedQuantity,
    required double unitCostForeign,
    required double exchangeRateToYer,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) {
    if (!FinancialMath.isFinitePositive(addedQuantity)) {
      return AccountingResult.failure(
        'الكمية المضافة يجب أن تكون أكبر من صفر.',
        errorCode: 'INVALID_QUANTITY',
      );
    }
    if (!FinancialMath.isFiniteNonNegative(unitCostForeign) ||
        !FinancialMath.isFinitePositive(exchangeRateToYer)) {
      return AccountingResult.failure(
        'التكلفة أو سعر الصرف غير صالح.',
        errorCode: 'INVALID_COST_OR_FX',
      );
    }

    final unitCostYer = unitCostForeign * exchangeRateToYer;
    final currentValueYer = item.quantityOnHand * item.weightedAvgCostYer;
    final addedValueYer = addedQuantity * unitCostYer;
    final newQuantity =
        FinancialMath.roundQuantity(item.quantityOnHand + addedQuantity);
    final newAvgCostYer = newQuantity > 0
        ? FinancialMath.roundMoney(
            (currentValueYer + addedValueYer) / newQuantity,
          )
        : 0.0;

    final updatedItem = item.copyWith(
      quantityOnHand: newQuantity,
      weightedAvgCostYer: newAvgCostYer,
    );

    recordAuditEvent(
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

  AccountingResult<(InventoryItem updatedItem, double cogsYer)>
      applySaleToInventory({
    required InventoryItem item,
    required double soldQuantity,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) {
    if (!FinancialMath.isFinitePositive(soldQuantity)) {
      return AccountingResult.failure(
        'الكمية المباعة يجب أن تكون أكبر من صفر.',
        errorCode: 'INVALID_QUANTITY',
      );
    }
    if (soldQuantity > item.quantityOnHand + 0.0001) {
      return AccountingResult.failure(
        'الكمية المطلوبة (${soldQuantity.toStringAsFixed(2)}) تتجاوز الرصيد المتاح (${item.quantityOnHand.toStringAsFixed(2)}).',
        errorCode: 'INSUFFICIENT_STOCK',
      );
    }

    final clampedSold = FinancialMath.roundQuantity(
      soldQuantity > item.quantityOnHand ? item.quantityOnHand : soldQuantity,
    );
    final cogsYer = FinancialMath.roundMoney(
      clampedSold * item.weightedAvgCostYer,
    );
    final remainingQty = FinancialMath.roundQuantity(
      (item.quantityOnHand - clampedSold).clamp(0.0, double.infinity),
    );

    final updatedItem = item.copyWith(
      quantityOnHand: remainingQty,
      weightedAvgCostYer: remainingQty == 0 ? 0.0 : item.weightedAvgCostYer,
    );

    recordAuditEvent(
      actorId: actorId,
      actorName: actorName,
      actorRole: actorRole,
      action: 'INVENTORY_SALE',
      entityType: 'INVENTORY_ITEM',
      entityId: item.id,
      details:
          'صرف ${clampedSold.toStringAsFixed(2)} ${item.unit} من (${item.name})؛ تكلفة البضاعة المباعة: ${cogsYer.toStringAsFixed(2)} ر.ي.',
    );

    return AccountingResult.success((updatedItem, cogsYer));
  }

  double calculateFxDifferenceYer({
    required double foreignAmount,
    required double bookedRateToYer,
    required double settlementOrCurrentRateToYer,
  }) {
    if (!foreignAmount.isFinite ||
        !bookedRateToYer.isFinite ||
        !settlementOrCurrentRateToYer.isFinite) {
      return 0.0;
    }
    return FinancialMath.roundMoney(
      foreignAmount * (settlementOrCurrentRateToYer - bookedRateToYer),
    );
  }

  bool _isWithinRange(DateTime value, DateTime? start, DateTime? end) {
    if (start != null) {
      final startBoundary = DateTime(start.year, start.month, start.day);
      if (value.isBefore(startBoundary)) return false;
    }
    if (end != null) {
      final endBoundary =
          DateTime(end.year, end.month, end.day, 23, 59, 59, 999);
      if (value.isAfter(endBoundary)) return false;
    }
    return true;
  }

  FinancialSnapshot buildFinancialSnapshot({
    required List<AccountNode> accounts,
    required List<JournalEntry> entries,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final debitByAcc = <String, double>{};
    final creditByAcc = <String, double>{};

    // تضمين الأرصدة الافتتاحية (الموجبة والسالبة) بدقة محاسبية كاملة
    for (final acc in accounts) {
      final opening = FinancialMath.roundMoney(acc.openingBalanceYer);
      if (opening == 0.0) {
        debitByAcc[acc.id] = 0.0;
        creditByAcc[acc.id] = 0.0;
      } else if (acc.normalBalance == NormalBalance.debit) {
        debitByAcc[acc.id] = opening > 0 ? opening : 0.0;
        creditByAcc[acc.id] = opening < 0 ? opening.abs() : 0.0;
      } else {
        creditByAcc[acc.id] = opening > 0 ? opening : 0.0;
        debitByAcc[acc.id] = opening < 0 ? opening.abs() : 0.0;
      }
    }

    for (final entry in entries) {
      if (entry.status != EntryStatus.posted &&
          entry.status != EntryStatus.locked &&
          entry.status != EntryStatus.reversed) {
        continue;
      }
      if (!_isWithinRange(entry.date, startDate, endDate)) {
        continue;
      }
      for (final line in entry.lines) {
        debitByAcc[line.accountId] =
            (debitByAcc[line.accountId] ?? 0.0) + line.debitYer;
        creditByAcc[line.accountId] =
            (creditByAcc[line.accountId] ?? 0.0) + line.creditYer;
      }
    }

    // بناء فهرس الأبناء لتجميع أرصدة الحسابات التجميعية (الأب) دون ازدواجية
    final childrenByParent = <String, List<AccountNode>>{};
    for (final acc in accounts) {
      final pid = acc.parentId;
      if (pid != null && pid.isNotEmpty) {
        childrenByParent.putIfAbsent(pid, () => []).add(acc);
      }
    }

    (double, double) computeTotalsForNode(
      AccountNode node,
      Set<String> visited,
    ) {
      if (!visited.add(node.id)) return (0.0, 0.0);
      var d = debitByAcc[node.id] ?? 0.0;
      var c = creditByAcc[node.id] ?? 0.0;
      if (!node.allowsDirectPosting) {
        final children = childrenByParent[node.id] ?? const <AccountNode>[];
        for (final child in children) {
          final (childD, childC) = computeTotalsForNode(child, visited);
          d += childD;
          c += childC;
        }
      }
      return (FinancialMath.roundMoney(d), FinancialMath.roundMoney(c));
    }

    final summaries = <AccountBalanceSummary>[];
    var totalAssets = 0.0;
    var totalLiabilities = 0.0;
    var totalEquity = 0.0;
    var totalRevenue = 0.0;
    var totalExpenses = 0.0;
    var tbDebit = 0.0;
    var tbCredit = 0.0;

    for (final acc in accounts) {
      final (d, c) = computeTotalsForNode(acc, <String>{});
      final net = FinancialMath.roundMoney(
        acc.normalBalance == NormalBalance.debit ? (d - c) : (c - d),
      );

      summaries.add(
        AccountBalanceSummary(
          account: acc,
          debitTotalYer: d,
          creditTotalYer: c,
          netBalanceYer: net,
          isRollup: !acc.allowsDirectPosting,
        ),
      );

      if (acc.allowsDirectPosting) {
        tbDebit += d;
        tbCredit += c;

        switch (acc.type) {
          case AccountType.asset:
            totalAssets += (d - c);
            break;
          case AccountType.liability:
            totalLiabilities += (c - d);
            break;
          case AccountType.equity:
            totalEquity += (c - d);
            break;
          case AccountType.revenue:
            totalRevenue += (c - d);
            break;
          case AccountType.expense:
            totalExpenses += (d - c);
            break;
        }
      }
    }

    final roundedRevenue = FinancialMath.roundMoney(totalRevenue);
    final roundedExpenses = FinancialMath.roundMoney(totalExpenses);
    final netIncome = FinancialMath.roundMoney(roundedRevenue - roundedExpenses);

    return FinancialSnapshot(
      accountBalances: List.unmodifiable(summaries),
      totalAssetsYer: FinancialMath.roundMoney(totalAssets),
      totalLiabilitiesYer: FinancialMath.roundMoney(totalLiabilities),
      totalEquityYer: FinancialMath.roundMoney(totalEquity + netIncome),
      totalRevenueYer: roundedRevenue,
      totalExpensesYer: roundedExpenses,
      netIncomeYer: netIncome,
      trialBalanceDebitYer: FinancialMath.roundMoney(tbDebit),
      trialBalanceCreditYer: FinancialMath.roundMoney(tbCredit),
      periodStart: startDate,
      periodEnd: endDate,
    );
  }
}
