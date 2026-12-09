import '../models/accounting_models.dart';

class AccountBalanceSummary {
  final AccountNode account;
  final double debitTotalYer;
  final double creditTotalYer;
  final double netBalanceYer;

  const AccountBalanceSummary({
    required this.account,
    required this.debitTotalYer,
    required this.creditTotalYer,
    required this.netBalanceYer,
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
  });

  bool get isTrialBalanceBalanced =>
      (trialBalanceDebitYer - trialBalanceCreditYer).abs() < 0.01;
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

  String _computeSimpleChainHash({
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

  void _recordAudit({
    required String actorId,
    required String actorName,
    required UserRole actorRole,
    required String action,
    required String entityType,
    required String entityId,
    required String details,
  }) {
    final id = 'AUD-${DateTime.now().microsecondsSinceEpoch}';
    final prevHash =
        _auditLogs.isNotEmpty ? (_auditLogs.last.entryHash ?? 'GENESIS') : 'GENESIS';
    final entryHash = _computeSimpleChainHash(
      previousHash: prevHash,
      id: id,
      action: action,
      entityId: entityId,
      details: details,
    );

    _auditLogs.add(
      AuditLogRecord(
        id: id,
        actorId: actorId,
        actorName: actorName,
        actorRole: actorRole,
        action: action,
        entityType: entityType,
        entityId: entityId,
        timestamp: DateTime.now(),
        details: details,
        previousHash: prevHash,
        entryHash: entryHash,
      ),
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
      );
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

    if (entry.status == EntryStatus.posted ||
        entry.status == EntryStatus.locked ||
        entry.status == EntryStatus.reversed) {
      return AccountingResult.failure(
        'هذا القيد مرحّل أو مقفل أو معكوس مسبقاً ولا يمكن إعادة ترحيله مباشرة.',
      );
    }

    if (isDateInLockedPeriod(entry.date)) {
      return AccountingResult.failure(
        'لا يمكن ترحيل القيد؛ الفترة المالية الخاصة بتاريخ القيد مقفلة.',
      );
    }

    if (entry.lines.length < 2) {
      return AccountingResult.failure(
        'القيد المزدوج يتطلب سطرين على الأقل (طرف مدين وطرف دائن).',
      );
    }

    var hasDebit = false;
    var hasCredit = false;

    for (final line in entry.lines) {
      if (line.debitForeign < 0 || line.creditForeign < 0) {
        return AccountingResult.failure(
          'لا يُسمح بقيم سالبة في المدين أو الدائن.',
        );
      }
      if (line.debitForeign > 0 && line.creditForeign > 0) {
        return AccountingResult.failure(
          'لا يُسمح بوضع مبلغ مدين ودائن معاً في نفس السطر.',
        );
      }
      if (line.debitForeign == 0 && line.creditForeign == 0) {
        return AccountingResult.failure('يوجد سطر في القيد بقيمة صفرية.');
      }
      if (line.exchangeRateToYer <= 0) {
        return AccountingResult.failure(
          'سعر الصرف مقابل الريال اليمني يجب أن يكون أكبر من صفر.',
        );
      }
      if (line.debitForeign > 0) hasDebit = true;
      if (line.creditForeign > 0) hasCredit = true;

      final account = accountsById[line.accountId];
      if (account == null) {
        return AccountingResult.failure(
          'الحساب (${line.accountName}) غير موجود في شجرة الحسابات.',
        );
      }
      if (!account.isActive) {
        return AccountingResult.failure(
          'الحساب (${account.name}) غير نشط/موقوف.',
        );
      }
      if (!account.allowsDirectPosting) {
        return AccountingResult.failure(
          'الحساب (${account.name}) حساب تجميعي ولا يقبل الترحيل المباشر.',
        );
      }
    }

    if (!hasDebit || !hasCredit) {
      return AccountingResult.failure(
        'يجب أن يحتوي القيد على طرف مدين واحد على الأقل وطرف دائن واحد على الأقل.',
      );
    }

    if (!entry.isBalancedYer) {
      return AccountingResult.failure(
        'القيد غير متوازن بالعملة الأساسية (YER): المدين ${entry.totalDebitYer.toStringAsFixed(2)} والدائن ${entry.totalCreditYer.toStringAsFixed(2)}.',
      );
    }

    final postedEntry = entry.copyWith(
      lines: List.unmodifiable(entry.lines),
      status: EntryStatus.posted,
      postedBy: actorName,
      postedAt: DateTime.now(),
    );

    _recordAudit(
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
      );
    }
    if (originalEntry.status != EntryStatus.posted) {
      return AccountingResult.failure(
        'يمكن عكس القيود المرحّلة فقط وغير المقفلة أو المعكوسة.',
      );
    }
    if (isDateInLockedPeriod(reversalDate)) {
      return AccountingResult.failure(
        'لا يمكن تسجيل القيد العكسي في فترة مالية مقفلة.',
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
          ),
        )
        .toList();

    final reversalDraft = JournalEntry(
      id: 'REV-${DateTime.now().microsecondsSinceEpoch}',
      referenceNumber: reversalReference,
      date: reversalDate,
      voucherType: VoucherType.reversal,
      description:
          'قيد عكسي للقيد رقم ${originalEntry.referenceNumber} (${originalEntry.description})',
      documentRef: originalEntry.referenceNumber,
      lines: reversedLines,
      status: EntryStatus.draft,
      createdBy: actorName,
      createdAt: DateTime.now(),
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
      );
    }

    final postedReversal = postRes.data!;
    final updatedOriginal = originalEntry.copyWith(
      status: EntryStatus.reversed,
      reversedByEntryId: postedReversal.id,
    );

    _recordAudit(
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
      _recordAudit(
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
    if (addedQuantity <= 0) {
      return AccountingResult.failure(
        'الكمية المضافة يجب أن تكون أكبر من صفر.',
      );
    }
    if (unitCostForeign < 0 || exchangeRateToYer <= 0) {
      return AccountingResult.failure('التكلفة أو سعر الصرف غير صالح.');
    }

    final unitCostYer = unitCostForeign * exchangeRateToYer;
    final currentValueYer = item.quantityOnHand * item.weightedAvgCostYer;
    final addedValueYer = addedQuantity * unitCostYer;
    final newQuantity = item.quantityOnHand + addedQuantity;
    final newAvgCostYer = newQuantity > 0
        ? (currentValueYer + addedValueYer) / newQuantity
        : 0.0;

    final updatedItem = item.copyWith(
      quantityOnHand: newQuantity,
      weightedAvgCostYer: newAvgCostYer,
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

  AccountingResult<(InventoryItem updatedItem, double cogsYer)>
      applySaleToInventory({
    required InventoryItem item,
    required double soldQuantity,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) {
    if (soldQuantity <= 0) {
      return AccountingResult.failure('الكمية المباعة يجب أن تكون أكبر من صفر.');
    }
    if (soldQuantity > item.quantityOnHand + 0.0001) {
      return AccountingResult.failure(
        'الكمية المطلوبة (${soldQuantity.toStringAsFixed(2)}) تتجاوز الرصيد المتاح (${item.quantityOnHand.toStringAsFixed(2)}).',
      );
    }

    final clampedSold =
        soldQuantity > item.quantityOnHand ? item.quantityOnHand : soldQuantity;
    final cogsYer = clampedSold * item.weightedAvgCostYer;
    final remainingQty =
        (item.quantityOnHand - clampedSold).clamp(0.0, double.infinity);

    final updatedItem = item.copyWith(
      quantityOnHand: remainingQty,
      weightedAvgCostYer: remainingQty == 0 ? 0.0 : item.weightedAvgCostYer,
    );

    _recordAudit(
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
    return foreignAmount * (settlementOrCurrentRateToYer - bookedRateToYer);
  }

  FinancialSnapshot buildFinancialSnapshot({
    required List<AccountNode> accounts,
    required List<JournalEntry> entries,
  }) {
    final debitByAcc = <String, double>{};
    final creditByAcc = <String, double>{};

    for (final acc in accounts) {
      debitByAcc[acc.id] =
          acc.openingBalanceYer > 0 && acc.normalBalance == NormalBalance.debit
              ? acc.openingBalanceYer
              : 0.0;
      creditByAcc[acc.id] =
          acc.openingBalanceYer > 0 && acc.normalBalance == NormalBalance.credit
              ? acc.openingBalanceYer
              : 0.0;
    }

    for (final entry in entries) {
      if (entry.status != EntryStatus.posted &&
          entry.status != EntryStatus.locked &&
          entry.status != EntryStatus.reversed) {
        continue;
      }
      for (final line in entry.lines) {
        debitByAcc[line.accountId] =
            (debitByAcc[line.accountId] ?? 0.0) + line.debitYer;
        creditByAcc[line.accountId] =
            (creditByAcc[line.accountId] ?? 0.0) + line.creditYer;
      }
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
      final d = debitByAcc[acc.id] ?? 0.0;
      final c = creditByAcc[acc.id] ?? 0.0;
      final net =
          acc.normalBalance == NormalBalance.debit ? (d - c) : (c - d);

      summaries.add(
        AccountBalanceSummary(
          account: acc,
          debitTotalYer: d,
          creditTotalYer: c,
          netBalanceYer: net,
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

    final netIncome = totalRevenue - totalExpenses;

    return FinancialSnapshot(
      accountBalances: summaries,
      totalAssetsYer: totalAssets,
      totalLiabilitiesYer: totalLiabilities,
      totalEquityYer: totalEquity + netIncome,
      totalRevenueYer: totalRevenue,
      totalExpensesYer: totalExpenses,
      netIncomeYer: netIncome,
      trialBalanceDebitYer: tbDebit,
      trialBalanceCreditYer: tbCredit,
    );
  }
}
