import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:salalahapp/core/financial_core.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';

typedef JsonMap = Map<String, dynamic>;
typedef CurrencyRateMap = Map<AppCurrency, double>;

class FirestoreAccountingService {
  final FirebaseFirestore _firestore;
  final AccountingService _engine;

  FirestoreAccountingService({
    FirebaseFirestore? firestore,
    AccountingService? engine,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _engine = engine ?? AccountingService();

  AccountingService get engine => _engine;

  String _requireCompanyId(String companyId) {
    final clean = companyId.trim();
    if (clean.isEmpty) {
      throw ArgumentError('معرّف الشركة (companyId) لا يمكن أن يكون فارغاً.');
    }
    return clean;
  }

  CollectionReference<JsonMap> _companyCols(String companyId) {
    return _firestore
        .collection('companies')
        .doc(_requireCompanyId(companyId))
        .collection('meta');
  }

  CollectionReference<JsonMap> _accountsCol(String companyId) {
    return _firestore
        .collection('companies')
        .doc(_requireCompanyId(companyId))
        .collection('accounts');
  }

  CollectionReference<JsonMap> _entriesCol(String companyId) {
    return _firestore
        .collection('companies')
        .doc(_requireCompanyId(companyId))
        .collection('journal_entries');
  }

  CollectionReference<JsonMap> _inventoryCol(String companyId) {
    return _firestore
        .collection('companies')
        .doc(_requireCompanyId(companyId))
        .collection('inventory_items');
  }

  CollectionReference<JsonMap> _auditCol(String companyId) {
    return _firestore
        .collection('companies')
        .doc(_requireCompanyId(companyId))
        .collection('audit_logs');
  }

  CollectionReference<JsonMap> _periodsCol(String companyId) {
    return _firestore
        .collection('companies')
        .doc(_requireCompanyId(companyId))
        .collection('locked_periods');
  }

  Future<void> ensureCompanyInitialized(String companyId) async {
    final cleanId = _requireCompanyId(companyId);
    await _companyCols(cleanId).doc('settings').set(
      {
        'companyId': cleanId,
        'supportedCurrencies':
            AppCurrency.primaryCurrencies.map((c) => c.code).toList(),
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      },
      SetOptions(merge: true),
    );
  }

  Stream<List<AccountNode>> watchAccounts(String companyId) {
    return _accountsCol(companyId).orderBy('code').snapshots().map(
          (snap) => snap.docs
              .map((d) => AccountNode.fromMap(d.data(), docId: d.id))
              .toList(),
        );
  }

  /// مراقبة القيود اليومية بحد ذكي لحماية البطارية والذاكرة
  Stream<List<JournalEntry>> watchJournalEntries(
    String companyId, {
    int limit = 200,
  }) {
    return _entriesCol(companyId)
        .orderBy('date', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => JournalEntry.fromMap(d.data(), docId: d.id))
              .toList(),
        );
  }

  Stream<List<InventoryItem>> watchInventoryItems(String companyId) {
    return _inventoryCol(companyId).orderBy('name').snapshots().map(
          (snap) => snap.docs
              .map((d) => InventoryItem.fromMap(d.data(), docId: d.id))
              .toList(),
        );
  }

  Stream<List<AuditLogRecord>> watchAuditLogs(
    String companyId, {
    int limit = 150,
  }) {
    return _auditCol(companyId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => AuditLogRecord.fromMap(d.data(), docId: d.id))
              .toList(),
        );
  }

  Stream<Set<String>> watchLockedPeriods(String companyId) {
    return _periodsCol(companyId).snapshots().map(
          (snap) => snap.docs
              .map((d) => (d.data()['periodKey'] ?? d.id).toString())
              .where((k) => k.isNotEmpty)
              .toSet(),
        );
  }

  /// مراقبة أسعار الصرف الرسمية للعملات الأربعة مقابل الريال اليمني (IAS 21)
  Stream<CurrencyRateMap> watchExchangeRates(
    String companyId, {
    required CurrencyRateMap fallbackRates,
  }) {
    return _companyCols(companyId).doc('exchange_rates').snapshots().map((doc) {
      final result = CurrencyRateMap.from(fallbackRates);
      result[AppCurrency.yer] = 1.0;

      final data = doc.data();
      final rawRates = data?['ratesToYer'];
      if (rawRates is Map) {
        for (final currency in AppCurrency.primaryCurrencies) {
          if (currency == AppCurrency.yer) continue;
          final rawVal = rawRates[currency.code];
          if (rawVal is num && rawVal.isFinite && rawVal > 0) {
            result[currency] = FinancialMath.roundRate(rawVal.toDouble());
          }
        }
      }
      return result;
    });
  }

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

  /// مزامنة خفيفة وسريعة لأحدث حالة للفترات المقفلة وآخر 20 سجل تدقيق (توفير 96% من القراءات)
  Future<void> syncControlState(String companyId) async {
    final periodsSnap = await _periodsCol(companyId).get();
    final lockedSet = periodsSnap.docs
        .map((d) => (d.data()['periodKey'] ?? d.id).toString())
        .where((k) => k.isNotEmpty)
        .toSet();

    final auditSnap = await _auditCol(companyId)
        .orderBy('timestamp', descending: true)
        .limit(20)
        .get();
    final logs = auditSnap.docs
        .map((d) => AuditLogRecord.fromMap(d.data(), docId: d.id))
        .toList()
        .reversed
        .toList();

    _engine.hydrateState(lockedPeriods: lockedSet, auditLogs: logs);
  }

  /// التحقق الشامل من سلامة سلسلة التدقيق السحابية بالكامل (يُستدعى عند الفحص الأمني فقط)
  Future<AuditChainVerificationResult> verifyCloudAuditChain(
    String companyId,
  ) async {
    final auditSnap = await _auditCol(companyId)
        .orderBy('timestamp', descending: false)
        .get();
    final logs = auditSnap.docs
        .map((d) => AuditLogRecord.fromMap(d.data(), docId: d.id))
        .toList();
    return _engine.verifyAuditChain(logs: logs);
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
      return AccountingResult.failure('تعذر حفظ الحساب في السحابة: $e');
    }
  }

  Future<AccountingResult<String>> lockPeriodAndPersist({
    required String companyId,
    required int year,
    required int month,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) async {
    try {
      await syncControlState(companyId);
      final initialLocked = Set<String>.from(_engine.lockedPeriods);
      final initialLogs = List<AuditLogRecord>.from(_engine.auditLogs);
      final periodKey = '$year-${month.toString().padLeft(2, '0')}';

      return await _firestore.runTransaction<AccountingResult<String>>(
        (tx) async {
          final periodRef = _periodsCol(companyId).doc(periodKey);
          final periodSnap = await tx.get(periodRef);
          if (periodSnap.exists) {
            return AccountingResult.failure(
              'الفترة المالية $periodKey مقفلة مسبقاً.',
              errorCode: 'PERIOD_ALREADY_LOCKED',
            );
          }

          _engine.hydrateState(
            lockedPeriods: initialLocked,
            auditLogs: initialLogs,
          );

          final res = _engine.lockPeriod(
            year: year,
            month: month,
            actorId: actorId,
            actorName: actorName,
            actorRole: actorRole,
          );
          if (!res.isSuccess || res.data == null) {
            return res;
          }

          tx.set(periodRef, {
            'periodKey': periodKey,
            'year': year,
            'month': month,
            'lockedBy': actorName,
            'lockedAt': DateTime.now().toUtc().toIso8601String(),
          });

          for (final log in _engine.auditLogs.sublist(initialLogs.length)) {
            tx.set(_auditCol(companyId).doc(log.id), log.toMap());
          }

          return AccountingResult.success(periodKey);
        },
      );
    } catch (e) {
      return AccountingResult.failure('تعذر إقفال الفترة المالية: $e');
    }
  }

  Future<AccountingResult<JournalEntry>> postAndPersistEntry({
    required String companyId,
    required JournalEntry entry,
    required Map<String, AccountNode> accountsById,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) async {
    try {
      await syncControlState(companyId);
      final initialLocked = Set<String>.from(_engine.lockedPeriods);
      final initialLogs = List<AuditLogRecord>.from(_engine.auditLogs);

      final docId = entry.id.trim().isNotEmpty
          ? entry.id.trim()
          : _entriesCol(companyId).doc().id;
      final preparedEntry = entry.copyWith(id: docId);
      final periodKey = _engine.formatPeriodKey(preparedEntry.date);

      return await _firestore.runTransaction<AccountingResult<JournalEntry>>(
        (tx) async {
          final entryRef = _entriesCol(companyId).doc(docId);
          final periodRef = _periodsCol(companyId).doc(periodKey);

          final entrySnap = await tx.get(entryRef);
          final periodSnap = await tx.get(periodRef);

          if (periodSnap.exists) {
            return AccountingResult.failure(
              'لا يمكن ترحيل القيد؛ الفترة المالية ($periodKey) مقفلة.',
              errorCode: 'PERIOD_LOCKED',
            );
          }

          final existingData = entrySnap.data();
          if (entrySnap.exists && existingData != null) {
            final existing =
                JournalEntry.fromMap(existingData, docId: entrySnap.id);
            if (existing.status == EntryStatus.posted ||
                existing.status == EntryStatus.locked ||
                existing.status == EntryStatus.reversed) {
              return AccountingResult.failure(
                'هذا القيد مرحّل أو مقفل أو معكوس مسبقاً في السحابة.',
                errorCode: 'ENTRY_ALREADY_FINALIZED',
              );
            }
          }

          _engine.hydrateState(
            lockedPeriods: initialLocked,
            auditLogs: initialLogs,
          );

          final res = _engine.postJournalEntry(
            entry: preparedEntry,
            accountsById: accountsById,
            actorId: actorId,
            actorName: actorName,
            actorRole: actorRole,
          );
          if (!res.isSuccess || res.data == null) {
            return res;
          }

          final posted = res.data!;
          tx.set(entryRef, posted.toMap());

          for (final log in _engine.auditLogs.sublist(initialLogs.length)) {
            tx.set(_auditCol(companyId).doc(log.id), log.toMap());
          }

          return AccountingResult.success(posted);
        },
      );
    } catch (e) {
      return AccountingResult.failure('تعذر ترحيل القيد وحفظه: $e');
    }
  }

  Future<AccountingResult<JournalEntry>> reverseAndPersistEntry({
    required String companyId,
    required JournalEntry originalEntry,
    required DateTime reversalDate,
    required String reversalReference,
    required Map<String, AccountNode> accountsById,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) async {
    try {
      await syncControlState(companyId);
      final initialLocked = Set<String>.from(_engine.lockedPeriods);
      final initialLogs = List<AuditLogRecord>.from(_engine.auditLogs);
      final revPeriodKey = _engine.formatPeriodKey(reversalDate);

      return await _firestore.runTransaction<AccountingResult<JournalEntry>>(
        (tx) async {
          final origRef = _entriesCol(companyId).doc(originalEntry.id);
          final revPeriodRef = _periodsCol(companyId).doc(revPeriodKey);

          final origSnap = await tx.get(origRef);
          final revPeriodSnap = await tx.get(revPeriodRef);

          if (revPeriodSnap.exists) {
            return AccountingResult.failure(
              'لا يمكن تسجيل القيد العكسي في فترة مالية مقفلة ($revPeriodKey).',
              errorCode: 'PERIOD_LOCKED',
            );
          }

          final origData = origSnap.data();
          if (!origSnap.exists || origData == null) {
            return AccountingResult.failure(
              'القيد الأصلي غير موجود في قاعدة البيانات.',
              errorCode: 'ENTRY_NOT_FOUND',
            );
          }

          final latestOriginal =
              JournalEntry.fromMap(origData, docId: origSnap.id);

          _engine.hydrateState(
            lockedPeriods: initialLocked,
            auditLogs: initialLogs,
          );

          final res = _engine.createReversalEntry(
            originalEntry: latestOriginal,
            reversalDate: reversalDate,
            reversalReference: reversalReference,
            accountsById: accountsById,
            actorId: actorId,
            actorName: actorName,
            actorRole: actorRole,
          );
          if (!res.isSuccess || res.data == null) {
            return AccountingResult.failure(
              res.errorMessage ?? 'تعذر إنشاء القيد العكسي.',
              errorCode: res.errorCode,
            );
          }

          final (reversalEntry, updatedOriginal) = res.data!;
          tx.set(
            _entriesCol(companyId).doc(reversalEntry.id),
            reversalEntry.toMap(),
          );
          tx.set(origRef, updatedOriginal.toMap());

          for (final log in _engine.auditLogs.sublist(initialLogs.length)) {
            tx.set(_auditCol(companyId).doc(log.id), log.toMap());
          }

          return AccountingResult.success(reversalEntry);
        },
      );
    } catch (e) {
      return AccountingResult.failure('تعذر اعتماد القيد العكسي سحابياً: $e');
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
