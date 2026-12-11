import 'package:flutter_test/flutter_test.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';
import 'package:salalahapp/services/financial_report_export_service.dart';
import 'package:salalahapp/services/fx_revaluation_service.dart';

void main() {
  late AccountingService service;
  late AccountNode cashYer;
  late AccountNode bankUsd;
  late AccountNode capital;
  late AccountNode salesRevenue;
  late AccountNode fxGainLoss;
  late Map<String, AccountNode> accountsById;

  setUp(() {
    service = AccountingService();

    cashYer = const AccountNode(
      id: '1101',
      code: '1101',
      level: 3,
      name: 'الصندوق الرئيسي بالريال اليمني',
      type: AccountType.asset,
      normalBalance: NormalBalance.debit,
      allowsDirectPosting: true,
    );
    bankUsd = const AccountNode(
      id: '1102',
      code: '1102',
      level: 3,
      name: 'البنك بالدولار الأمريكي',
      type: AccountType.asset,
      normalBalance: NormalBalance.debit,
      allowsDirectPosting: true,
    );
    capital = const AccountNode(
      id: '3101',
      code: '3101',
      level: 3,
      name: 'رأس المال المدفوع',
      type: AccountType.equity,
      normalBalance: NormalBalance.credit,
      allowsDirectPosting: true,
    );
    salesRevenue = const AccountNode(
      id: '4101',
      code: '4101',
      level: 3,
      name: 'إيرادات المبيعات',
      type: AccountType.revenue,
      normalBalance: NormalBalance.credit,
      allowsDirectPosting: true,
    );
    fxGainLoss = const AccountNode(
      id: '4201',
      code: '4201',
      level: 3,
      name: 'أرباح وخسائر فروقات العملة (IAS 21)',
      type: AccountType.revenue,
      normalBalance: NormalBalance.credit,
      allowsDirectPosting: true,
    );

    accountsById = {
      cashYer.id: cashYer,
      bankUsd.id: bankUsd,
      capital.id: capital,
      salesRevenue.id: salesRevenue,
      fxGainLoss.id: fxGainLoss,
    };
  });

  test('1. رفض القيد غير المتوازن واعتماد القيد المزدوج المتوازن', () {
    final unbalanced = JournalEntry(
      id: 'JE-UNBAL',
      referenceNumber: 'JV-001',
      date: DateTime(2026, 12, 1),
      voucherType: VoucherType.journal,
      description: 'قيد اختبار غير متوازن',
      lines: const [
        JournalLine(
          accountId: '1101',
          accountName: 'الصندوق',
          debitForeign: 10000,
          creditForeign: 0,
          currency: AppCurrency.yer,
          exchangeRateToYer: 1.0,
        ),
        JournalLine(
          accountId: '3101',
          accountName: 'رأس المال',
          debitForeign: 0,
          creditForeign: 9500,
          currency: AppCurrency.yer,
          exchangeRateToYer: 1.0,
        ),
      ],
      status: EntryStatus.draft,
      createdBy: 'أبو سالم',
      createdAt: DateTime(2026, 12, 1),
    );

    final failRes = service.postJournalEntry(
      entry: unbalanced,
      accountsById: accountsById,
      actorId: 'owner',
      actorName: 'أبو سالم',
      actorRole: UserRole.owner,
    );
    expect(failRes.isSuccess, isFalse);
    expect(failRes.errorCode, 'UNBALANCED_ENTRY');

    final balanced = unbalanced.copyWith(
      id: 'JE-BAL',
      lines: const [
        JournalLine(
          accountId: '1101',
          accountName: 'الصندوق',
          debitForeign: 10000,
          creditForeign: 0,
          currency: AppCurrency.yer,
          exchangeRateToYer: 1.0,
        ),
        JournalLine(
          accountId: '3101',
          accountName: 'رأس المال',
          debitForeign: 0,
          creditForeign: 10000,
          currency: AppCurrency.yer,
          exchangeRateToYer: 1.0,
        ),
      ],
    );

    final okRes = service.postJournalEntry(
      entry: balanced,
      accountsById: accountsById,
      actorId: 'owner',
      actorName: 'أبو سالم',
      actorRole: UserRole.owner,
    );
    expect(okRes.isSuccess, isTrue);
    expect(okRes.data?.status, EntryStatus.posted);
  });

  test('2. حماية القيود المرحّلة ضد الحذف وإنشاء قيد عكسي مستقل', () {
    final entry = JournalEntry(
      id: 'JE-100',
      referenceNumber: 'JV-100',
      date: DateTime(2026, 12, 2),
      voucherType: VoucherType.receipt,
      description: 'إيداع رأس مال',
      lines: const [
        JournalLine(
          accountId: '1101',
          accountName: 'الصندوق',
          debitForeign: 50000,
          creditForeign: 0,
          currency: AppCurrency.yer,
          exchangeRateToYer: 1.0,
        ),
        JournalLine(
          accountId: '3101',
          accountName: 'رأس المال',
          debitForeign: 0,
          creditForeign: 50000,
          currency: AppCurrency.yer,
          exchangeRateToYer: 1.0,
        ),
      ],
      status: EntryStatus.draft,
      createdBy: 'أبو سالم',
      createdAt: DateTime(2026, 12, 2),
    );

    final posted = service
        .postJournalEntry(
          entry: entry,
          accountsById: accountsById,
          actorId: 'owner',
          actorName: 'أبو سالم',
          actorRole: UserRole.owner,
        )
        .data!;

    final deleteGuard = service.guardMutationOnEntry(
      entry: posted,
      requestedAction: 'DELETE',
      actorId: 'owner',
      actorName: 'أبو سالم',
      actorRole: UserRole.owner,
    );
    expect(deleteGuard.isSuccess, isFalse);
    expect(deleteGuard.errorCode, 'IMMUTABLE_ENTRY');

    final revRes = service.createReversalEntry(
      originalEntry: posted,
      reversalDate: DateTime(2026, 12, 3),
      reversalReference: 'REV-JV-100',
      accountsById: accountsById,
      actorId: 'owner',
      actorName: 'أبو سالم',
      actorRole: UserRole.owner,
    );
    expect(revRes.isSuccess, isTrue);
    expect(revRes.data?.$2.status, EntryStatus.reversed);
  });

  test('3. إقفال الفترة المحاسبية ومنع الترحيل فيها', () {
    final lockRes = service.lockPeriod(
      year: 2026,
      month: 11,
      actorId: 'owner',
      actorName: 'أبو سالم',
      actorRole: UserRole.owner,
    );
    expect(lockRes.isSuccess, isTrue);

    final entryInLocked = JournalEntry(
      id: 'JE-LOCK',
      referenceNumber: 'JV-LOCK',
      date: DateTime(2026, 11, 15),
      voucherType: VoucherType.journal,
      description: 'قيد في شهر مقفل',
      lines: const [
        JournalLine(
          accountId: '1101',
          accountName: 'الصندوق',
          debitForeign: 1000,
          creditForeign: 0,
          currency: AppCurrency.yer,
          exchangeRateToYer: 1.0,
        ),
        JournalLine(
          accountId: '3101',
          accountName: 'رأس المال',
          debitForeign: 0,
          creditForeign: 1000,
          currency: AppCurrency.yer,
          exchangeRateToYer: 1.0,
        ),
      ],
      status: EntryStatus.draft,
      createdBy: 'أبو سالم',
      createdAt: DateTime(2026, 11, 15),
    );

    final postRes = service.postJournalEntry(
      entry: entryInLocked,
      accountsById: accountsById,
      actorId: 'owner',
      actorName: 'أبو سالم',
      actorRole: UserRole.owner,
    );
    expect(postRes.isSuccess, isFalse);
    expect(postRes.errorCode, 'PERIOD_LOCKED');
  });

  test('4. سلامة سلسلة التدقيق SHA-256 واكتشاف أي تلاعب', () {
    service.recordAuditEvent(
      actorId: 'owner',
      actorName: 'أبو سالم',
      actorRole: UserRole.owner,
      action: 'TEST_1',
      entityType: 'SYSTEM',
      entityId: '1',
      details: 'حدث أول',
    );
    service.recordAuditEvent(
      actorId: 'owner',
      actorName: 'أبو سالم',
      actorRole: UserRole.owner,
      action: 'TEST_2',
      entityType: 'SYSTEM',
      entityId: '2',
      details: 'حدث ثانٍ',
    );

    final validCheck = service.verifyAuditChain();
    expect(validCheck.isValid, isTrue);
    expect(validCheck.checkedRecords, 2);

    final tampered = [
      service.auditLogs[0],
      AuditLogRecord(
        id: service.auditLogs[1].id,
        actorId: service.auditLogs[1].actorId,
        actorName: service.auditLogs[1].actorName,
        actorRole: service.auditLogs[1].actorRole,
        action: service.auditLogs[1].action,
        entityType: service.auditLogs[1].entityType,
        entityId: service.auditLogs[1].entityId,
        timestamp: service.auditLogs[1].timestamp,
        details: 'تم تعديل البيان يدوياً',
        previousHash: service.auditLogs[1].previousHash,
        entryHash: service.auditLogs[1].entryHash,
      ),
    ];

    final tamperedCheck = service.verifyAuditChain(logs: tampered);
    expect(tamperedCheck.isValid, isFalse);
  });

  test('5. المخزون بالمتوسط المرجح للتكلفة (IAS 2)', () {
    const item = InventoryItem(
      id: 'ITM-1',
      sku: 'PALM-20L',
      name: 'زيت نخيل 20 لتر',
      unit: 'جالون',
      preferredCurrency: AppCurrency.yer,
      quantityOnHand: 100,
      weightedAvgCostYer: 10000,
      salePriceYer: 13000,
    );

    final buyRes = service.applyPurchaseToInventory(
      item: item,
      addedQuantity: 100,
      unitCostForeign: 12000,
      exchangeRateToYer: 1.0,
      actorId: 'owner',
      actorName: 'أبو سالم',
      actorRole: UserRole.owner,
    );
    expect(buyRes.isSuccess, isTrue);
    expect(buyRes.data?.quantityOnHand, 200);
    expect(buyRes.data?.weightedAvgCostYer, 11000);

    final saleRes = service.applySaleToInventory(
      item: buyRes.data!,
      soldQuantity: 50,
      actorId: 'owner',
      actorName: 'أبو سالم',
      actorRole: UserRole.owner,
    );
    expect(saleRes.isSuccess, isTrue);
    expect(saleRes.data?.$1.quantityOnHand, 150);
    expect(saleRes.data?.$2, 550000);
  });

  test('6. إعادة تقييم فروقات الصرف وفق معيار IAS 21 واستخراج التقارير', () {
    final usdDeposit = JournalEntry(
      id: 'JE-USD',
      referenceNumber: 'JV-USD',
      date: DateTime(2026, 12, 1),
      voucherType: VoucherType.receipt,
      description: 'إيداع 1000 دولار بسعر 530',
      lines: const [
        JournalLine(
          accountId: '1102',
          accountName: 'البنك بالدولار',
          debitForeign: 1000,
          creditForeign: 0,
          currency: AppCurrency.usd,
          exchangeRateToYer: 530.0,
        ),
        JournalLine(
          accountId: '4101',
          accountName: 'إيرادات',
          debitForeign: 0,
          creditForeign: 1000,
          currency: AppCurrency.usd,
          exchangeRateToYer: 530.0,
        ),
      ],
      status: EntryStatus.draft,
      createdBy: 'أبو سالم',
      createdAt: DateTime(2026, 12, 1),
    );

    final postedUsd = service
        .postJournalEntry(
          entry: usdDeposit,
          accountsById: accountsById,
          actorId: 'owner',
          actorName: 'أبو سالم',
          actorRole: UserRole.owner,
        )
        .data!;

    final fxService = FxRevaluationService(engine: service);
    final preview = fxService.previewRevaluation(
      accounts: accountsById.values.toList(),
      entries: [postedUsd],
      closingRatesToYer: const {AppCurrency.usd: 540.0},
      valuationDate: DateTime(2026, 12, 31),
      monetaryAccountIds: const {'1102'},
    );

    expect(preview.hasAdjustments, isTrue);
    expect(preview.netGainLossYer, 10000.0);

    final revalPost = fxService.buildAndPostRevaluationEntry(
      preview: preview,
      fxGainLossAccount: fxGainLoss,
      accountsById: accountsById,
      referenceNumber: 'FX-2026-12',
      actorId: 'owner',
      actorName: 'أبو سالم',
      actorRole: UserRole.owner,
    );
    expect(revalPost.isSuccess, isTrue);

    final snapshot = service.buildFinancialSnapshot(
      accounts: accountsById.values.toList(),
      entries: [postedUsd, revalPost.data!],
    );
    expect(snapshot.isTrialBalanceBalanced, isTrue);

    const exporter = FinancialReportExportService();
    final csv = exporter.buildTrialBalanceCsv(
      companyName: 'صلالة هب',
      currency: AppCurrency.yer,
      snapshot: snapshot,
      convertFromYer: (v) => v,
    );
    expect(csv.contains('ميزان المراجعة المعتمد'), isTrue);
  });
}
