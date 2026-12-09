import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';

typedef JsonMap = Map<String, dynamic>;

class FirestoreAccountingService {
  final FirebaseFirestore _firestore;
  final AccountingService _engine;

  FirestoreAccountingService({
    FirebaseFirestore? firestore,
    AccountingService? engine,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _engine = engine ?? AccountingService();

  AccountingService get engine => _engine;

  CollectionReference<JsonMap> _companyCols(String companyId) {
    return _firestore.collection('companies').doc(companyId).collection('meta');
  }

  CollectionReference<JsonMap> _accountsCol(String companyId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('accounts');
  }

  CollectionReference<JsonMap> _entriesCol(String companyId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('journal_entries');
  }

  CollectionReference<JsonMap> _inventoryCol(String companyId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory_items');
  }

  CollectionReference<JsonMap> _auditCol(String companyId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('audit_logs');
  }

  CollectionReference<JsonMap> _periodsCol(String companyId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('locked_periods');
  }

  Future<void> ensureCompanyInitialized(String companyId) async {
    await _companyCols(companyId).doc('settings').set(
      {
        'companyId': companyId,
        'updatedAt': DateTime.now().toIso8601String(),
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

  Stream<List<JournalEntry>> watchJournalEntries(String companyId) {
    return _entriesCol(companyId)
        .orderBy('date', descending: true)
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

  Stream<List<AuditLogRecord>> watchAuditLogs(String companyId) {
    return _auditCol(companyId)
        .orderBy('timestamp', descending: true)
        .limit(300)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => AuditLogRecord.fromMap(d.data(), docId: d.id))
              .toList(),
        );
  }

  Future<void> syncControlState(String companyId) async {
    final periodsSnap = await _periodsCol(companyId).get();
    final lockedSet = periodsSnap.docs
        .map((d) => (d.data()['periodKey'] ?? d.id).toString())
        .where((k) => k.isNotEmpty)
        .toSet();

    final auditSnap = await _auditCol(companyId)
        .orderBy('timestamp', descending: false)
        .limit(500)
        .get();
    final logs = auditSnap.docs
        .map((d) => AuditLogRecord.fromMap(d.data(), docId: d.id))
        .toList();

    _engine.hydrateState(lockedPeriods: lockedSet, auditLogs: logs);
  }

  Future<AccountingResult<bool>> saveAccount(
    String companyId,
    AccountNode account,
  ) async {
    try {
      final docId = account.id.isNotEmpty
          ? account.id
          : _accountsCol(companyId).doc().id;
      final cleanAccount = account.copyWith(id: docId);
      await _accountsCol(companyId)
          .doc(docId)
          .set(cleanAccount.toMap(), SetOptions(merge: true));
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

      final periodKey = res.data!;
      final batch = _firestore.batch();
      batch.set(_periodsCol(companyId).doc(periodKey), {
        'periodKey': periodKey,
        'year': year,
        'month': month,
        'lockedBy': actorName,
        'lockedAt': DateTime.now().toIso8601String(),
      });

      if (_engine.auditLogs.isNotEmpty) {
        final latestLog = _engine.auditLogs.last;
        batch.set(_auditCol(companyId).doc(latestLog.id), latestLog.toMap());
      }

      await batch.commit();
      return AccountingResult.success(periodKey);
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
      final res = _engine.postJournalEntry(
        entry: entry,
        accountsById: accountsById,
        actorId: actorId,
        actorName: actorName,
        actorRole: actorRole,
      );
      if (!res.isSuccess || res.data == null) {
        return res;
      }

      final posted = res.data!;
      final docId =
          posted.id.isNotEmpty ? posted.id : _entriesCol(companyId).doc().id;
      final finalEntry = posted.copyWith(id: docId);

      final batch = _firestore.batch();
      batch.set(_entriesCol(companyId).doc(docId), finalEntry.toMap());

      if (_engine.auditLogs.isNotEmpty) {
        final latestLog = _engine.auditLogs.last;
        batch.set(_auditCol(companyId).doc(latestLog.id), latestLog.toMap());
      }

      await batch.commit();
      return AccountingResult.success(finalEntry);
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
      final res = _engine.createReversalEntry(
        originalEntry: originalEntry,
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
        );
      }

      final (reversalEntry, updatedOriginal) = res.data!;
      final batch = _firestore.batch();
      batch.set(
        _entriesCol(companyId).doc(reversalEntry.id),
        reversalEntry.toMap(),
      );
      batch.set(
        _entriesCol(companyId).doc(updatedOriginal.id),
        updatedOriginal.toMap(),
      );

      for (final log in _engine.auditLogs.reversed.take(2)) {
        batch.set(_auditCol(companyId).doc(log.id), log.toMap());
      }

      await batch.commit();
      return AccountingResult.success(reversalEntry);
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
      final docId =
          item.id.isNotEmpty ? item.id : _inventoryCol(companyId).doc().id;
      final cleanItem = item.copyWith(id: docId);

      _engine.hydrateState(
        auditLogs: [
          ..._engine.auditLogs,
          AuditLogRecord(
            id: 'AUD-${DateTime.now().microsecondsSinceEpoch}',
            timestamp: DateTime.now(),
            actorId: actorId,
            actorName: actorName,
            actorRole: actorRole,
            action: actionLabel,
            entityType: 'INVENTORY_ITEM',
            entityId: docId,
            details: details,
          ),
        ],
      );

      final batch = _firestore.batch();
      batch.set(_inventoryCol(companyId).doc(docId), cleanItem.toMap());
      final latestLog = _engine.auditLogs.last;
      batch.set(_auditCol(companyId).doc(latestLog.id), latestLog.toMap());

      await batch.commit();
      return AccountingResult.success(cleanItem);
    } catch (e) {
      return AccountingResult.failure('تعذر حفظ حركة المخزون: $e');
    }
  }
}
