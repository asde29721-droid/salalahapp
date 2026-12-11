import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:salalahapp/core/financial_core.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';

part 'firestore_accounting_entries.dart';
part 'firestore_accounting_assets.dart';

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

  /// مزامنة خفيفة وسريعة لأحدث حالة للفترات المقفلة وآخر 20 سجل تدقيق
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

  /// التحقق الشامل من سلامة سلسلة التدقيق في النظام بالكامل (يُستدعى عند الفحص الأمني فقط)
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
}
