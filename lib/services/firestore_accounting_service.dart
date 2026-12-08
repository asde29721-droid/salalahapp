import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/accounting_models.dart';

class FirestoreAccountingService {
  final FirebaseFirestore _db;

  FirestoreAccountingService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference> _accountsCol(String companyId) =>
      _db.collection('companies').doc(companyId).collection('accounts');

  CollectionReference> _inventoryCol(String companyId) =>
      _db.collection('companies').doc(companyId).collection('inventory_items');

  CollectionReference> _journalsCol(String companyId) =>
      _db.collection('companies').doc(companyId).collection('journal_vouchers');

  CollectionReference> _auditLogsCol(String companyId) =>
      _db.collection('companies').doc(companyId).collection('audit_logs');

  DocumentReference> _settingsDoc(String companyId) =>
      _db.collection('companies').doc(companyId).collection('settings').doc('general');

  /// تهيئة البيانات الافتراضية للمنشأة لأول مرة إذا لم تكن موجودة
  Future<void> ensureDefaultCompanyData({
    required String companyId,
    required String companyName,
    required List<AccountNode> defaultAccounts,
    required List<InventoryItem> defaultInventory,
    required Map<AppCurrency, double> defaultRatesToYer,
  }) async {
    final settingsSnap = await _settingsDoc(companyId).get();
    if (!settingsSnap.exists) {
      await _settingsDoc(companyId).set({
        'companyId': companyId,
        'companyName': companyName,
        'baseCurrency': AppCurrency.yer.code,
        'lockedPeriods': <String>[],
        'exchangeRatesToYer': {
          for (final entry in defaultRatesToYer.entries)
            entry.key.code: entry.value,
        },
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
    }

    final existingAccounts = await _accountsCol(companyId).limit(1).get();
    if (existingAccounts.docs.isEmpty && defaultAccounts.isNotEmpty) {
      final batch = _db.batch();
      for (final acc in defaultAccounts) {
        batch.set(_accountsCol(companyId).doc(acc.id), acc.toMap());
      }
      await batch.commit();
    }

    final existingInventory = await _inventoryCol(companyId).limit(1).get();
    if (existingInventory.docs.isEmpty && defaultInventory.isNotEmpty) {
      final batch = _db.batch();
      for (final item in defaultInventory) {
        batch.set(_inventoryCol(companyId).doc(item.id), item.toMap());
      }
      await batch.commit();
    }
  }

  /// بث لحظي لشجرة الحسابات
  Stream<List<AccountNode>> watchAccounts(String companyId) {
    return _accountsCol(companyId).orderBy('code').snapshots().map(
          (snap) => snap.docs
              .map((doc) => AccountNode.fromMap(doc.data(), docId: doc.id))
              .toList(),
        );
  }

  /// بث لحظي لأصناف المخزون
  Stream<List<InventoryItem>> watchInventoryItems(String companyId) {
    return _inventoryCol(companyId).orderBy('sku').snapshots().map(
          (snap) => snap.docs
              .map((doc) => InventoryItem.fromMap(doc.data(), docId: doc.id))
              .toList(),
        );
  }

  /// بث لحظي للقيود اليومية
  Stream<List<JournalEntry>> watchJournalEntries(String companyId) {
    return _journalsCol(companyId)
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => JournalEntry.fromMap(doc.data(), docId: doc.id))
              .toList(),
        );
  }

  /// بث لحظي لسجل التدقيق
  Stream<List<AuditLogRecord>> watchAuditLogs(String companyId) {
    return _auditLogsCol(companyId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => AuditLogRecord.fromMap(doc.data(), docId: doc.id))
              .toList(),
        );
  }

  /// بث لحظي لأسعار الصرف والفترات المقفلة
  Stream> watchSettings(String companyId) {
    return _settingsDoc(companyId).snapshots().map((doc) => doc.data() ?? {});
  }

  Future<void> saveAccount(String companyId, AccountNode account) async {
    await _accountsCol(companyId)
        .doc(account.id)
        .set(account.toMap(), SetOptions(merge: true));
  }

  Future<void> saveInventoryItem(String companyId, InventoryItem item) async {
    await _inventoryCol(companyId)
        .doc(item.id)
        .set(item.toMap(), SetOptions(merge: true));
  }

  Future<void> saveJournalEntry(String companyId, JournalEntry entry) async {
    await _journalsCol(companyId)
        .doc(entry.id)
        .set(entry.toMap(), SetOptions(merge: true));
  }

  Future<void> saveAuditLog(String companyId, AuditLogRecord log) async {
    await _auditLogsCol(companyId)
        .doc(log.id)
        .set(log.toMap(), SetOptions(merge: true));
  }

  Future<void> saveLockedPeriods(
    String companyId,
    Set<String> lockedPeriods,
  ) async {
    await _settingsDoc(companyId).set({
      'lockedPeriods': lockedPeriods.toList()..sort(),
      'updatedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  }

  Future<void> saveExchangeRates(
    String companyId,
    Map<AppCurrency, double> ratesToYer,
  ) async {
    await _settingsDoc(companyId).set({
      'exchangeRatesToYer': {
        for (final entry in ratesToYer.entries)
          entry.key.code: entry.value,
      },
      'updatedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  }
}
