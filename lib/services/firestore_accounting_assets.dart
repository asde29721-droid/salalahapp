part of 'firestore_accounting_service.dart';

extension FirestoreAccountingAssets on FirestoreAccountingService {
  /// حفظ أسعار الصرف الرسمية وتوثيق التعديل في سلسلة التدقيق
  Future<AccountingResult<CurrencyRateMap>> saveExchangeRates({
    required String companyId,
    required CurrencyRateMap ratesToYer,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) async {
    if (actorRole != UserRole.owner) {
      return AccountingResult.failure(
        'تحديث أسعار الصرف الرسمية متاح لمالك النظام فقط.',
        errorCode: 'UNAUTHORIZED_OWNER_ONLY',
      );
    }

    try {
      final sanitized = CurrencyRateMap.of({AppCurrency.yer: 1.0});
      final serialized = <String, double>{AppCurrency.yer.code: 1.0};

      for (final entry in ratesToYer.entries) {
        if (entry.key == AppCurrency.yer) continue;
        if (!FinancialMath.isFinitePositive(entry.value)) {
          return AccountingResult.failure(
            'سعر الصرف للعملة (${entry.key.code}) يجب أن يكون أكبر من صفر.',
            errorCode: 'INVALID_FX_RATE',
          );
        }
        final rounded = FinancialMath.roundRate(entry.value);
        sanitized[entry.key] = rounded;
        serialized[entry.key.code] = rounded;
      }

      await syncControlState(companyId);

      final auditLog = _engine.recordAuditEvent(
        actorId: actorId,
        actorName: actorName,
        actorRole: actorRole,
        action: 'UPDATE_EXCHANGE_RATES',
        entityType: 'EXCHANGE_RATES',
        entityId: 'exchange_rates',
        details: 'تحديث أسعار الصرف الرسمية مقابل الريال اليمني: $serialized',
      );

      final batch = _firestore.batch();
      batch.set(
        _companyCols(companyId).doc('exchange_rates'),
        {
          'ratesToYer': serialized,
          'updatedBy': actorName,
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        },
        SetOptions(merge: true),
      );
      batch.set(_auditCol(companyId).doc(auditLog.id), auditLog.toMap());
      await batch.commit();

      return AccountingResult.success(sanitized);
    } catch (e) {
      return AccountingResult.failure('تعذر حفظ أسعار الصرف: $e');
    }
  }

  Future<AccountingResult<bool>> saveAccount(
    String companyId,
    AccountNode account, {
    String actorId = 'system',
    String actorName = 'النظام',
    UserRole actorRole = UserRole.owner,
  }) async {
    if (actorRole != UserRole.owner) {
      return AccountingResult.failure(
        'إضافة أو تعديل شجرة الحسابات متاح لمالك النظام فقط.',
        errorCode: 'UNAUTHORIZED_OWNER_ONLY',
      );
    }

    try {
      await syncControlState(companyId);
      final docId = account.id.trim().isNotEmpty
          ? account.id.trim()
          : _accountsCol(companyId).doc().id;
      final cleanAccount = account.copyWith(id: docId);

      final auditLog = _engine.recordAuditEvent(
        actorId: actorId,
        actorName: actorName,
        actorRole: actorRole,
        action: 'SAVE_ACCOUNT',
        entityType: 'ACCOUNT',
        entityId: docId,
        details:
            'حفظ/تحديث الحساب (${cleanAccount.code} - ${cleanAccount.name}) برصيد افتتاحي ${cleanAccount.openingBalanceYer.toStringAsFixed(2)} ر.ي.',
      );

      final batch = _firestore.batch();
      batch.set(
        _accountsCol(companyId).doc(docId),
        cleanAccount.toMap(),
        SetOptions(merge: true),
      );
      batch.set(_auditCol(companyId).doc(auditLog.id), auditLog.toMap());
      await batch.commit();

      return AccountingResult.success(true);
    } catch (e) {
      return AccountingResult.failure('تعذر حفظ الحساب في النظام: $e');
    }
  }

  Future<AccountingResult<InventoryItem>> saveInventoryItemAndAudit({
    required String companyId,
    required InventoryItem item,
    required String actionLabel,
    required String details,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) async {
    try {
      await syncControlState(companyId);
      final docId = item.id.trim().isNotEmpty
          ? item.id.trim()
          : _inventoryCol(companyId).doc().id;
      final cleanItem = item.copyWith(id: docId);

      final auditLog = _engine.recordAuditEvent(
        actorId: actorId,
        actorName: actorName,
        actorRole: actorRole,
        action: actionLabel,
        entityType: 'INVENTORY_ITEM',
        entityId: docId,
        details: details,
      );

      final batch = _firestore.batch();
      batch.set(_inventoryCol(companyId).doc(docId), cleanItem.toMap());
      batch.set(_auditCol(companyId).doc(auditLog.id), auditLog.toMap());

      await batch.commit();
      return AccountingResult.success(cleanItem);
    } catch (e) {
      return AccountingResult.failure('تعذر حفظ حركة المخزون: $e');
    }
  }

  /// تنفيذ حركة مخزون وترحيل قيدها المحاسبي معاً في معاملة ذرية واحدة (IAS 2)
  Future<AccountingResult<(InventoryItem, JournalEntry)>>
      persistInventoryWithJournalEntry({
    required String companyId,
    required InventoryItem item,
    required JournalEntry entry,
    required Map<String, AccountNode> accountsById,
    required String actionLabel,
    required String details,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) async {
    try {
      await syncControlState(companyId);
      final initialLocked = Set<String>.from(_engine.lockedPeriods);
      final initialLogs = List<AuditLogRecord>.from(_engine.auditLogs);

      final itemDocId = item.id.trim().isNotEmpty
          ? item.id.trim()
          : _inventoryCol(companyId).doc().id;
      final cleanItem = item.copyWith(id: itemDocId);

      final entryDocId = entry.id.trim().isNotEmpty
          ? entry.id.trim()
          : _entriesCol(companyId).doc().id;
      final preparedEntry = entry.copyWith(id: entryDocId);
      final periodKey = _engine.formatPeriodKey(preparedEntry.date);

      return await _firestore
          .runTransaction<AccountingResult<(InventoryItem, JournalEntry)>>(
        (tx) async {
          final periodRef = _periodsCol(companyId).doc(periodKey);
          final periodSnap = await tx.get(periodRef);
          if (periodSnap.exists) {
            return AccountingResult.failure(
              'لا يمكن اعتماد حركة المخزون؛ الفترة المالية ($periodKey) مقفلة.',
              errorCode: 'PERIOD_LOCKED',
            );
          }

          _engine.hydrateState(
            lockedPeriods: initialLocked,
            auditLogs: initialLogs,
          );

          final postRes = _engine.postJournalEntry(
            entry: preparedEntry,
            accountsById: accountsById,
            actorId: actorId,
            actorName: actorName,
            actorRole: actorRole,
          );
          if (!postRes.isSuccess || postRes.data == null) {
            return AccountingResult.failure(
              postRes.errorMessage ?? 'تعذر ترحيل قيد المخزون.',
              errorCode: postRes.errorCode,
            );
          }

          final postedEntry = postRes.data!;
          _engine.recordAuditEvent(
            actorId: actorId,
            actorName: actorName,
            actorRole: actorRole,
            action: actionLabel,
            entityType: 'INVENTORY_ITEM',
            entityId: itemDocId,
            details: '$details (القيد: ${postedEntry.referenceNumber})',
          );

          tx.set(_inventoryCol(companyId).doc(itemDocId), cleanItem.toMap());
          tx.set(_entriesCol(companyId).doc(entryDocId), postedEntry.toMap());

          for (final log in _engine.auditLogs.sublist(initialLogs.length)) {
            tx.set(_auditCol(companyId).doc(log.id), log.toMap());
          }

          return AccountingResult.success((cleanItem, postedEntry));
        },
      );
    } catch (e) {
      return AccountingResult.failure(
        'تعذر حفظ حركة المخزون وقيدها المحاسبي معاً: $e',
      );
    }
  }
}
