import 'package:salalahapp/core/financial_core.dart';
import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';

class FxRevaluationLinePreview {
  final String accountId;
  final String accountName;
  final AppCurrency currency;
  final double foreignBalance;
  final double carryingAmountYer;
  final double revaluedAmountYer;
  final double unrealizedGainLossYer;

  const FxRevaluationLinePreview({
    required this.accountId,
    required this.accountName,
    required this.currency,
    required this.foreignBalance,
    required this.carryingAmountYer,
    required this.revaluedAmountYer,
    required this.unrealizedGainLossYer,
  });
}

class FxRevaluationPreview {
  final DateTime valuationDate;
  final Map<AppCurrency, double> closingRatesToYer;
  final List<FxRevaluationLinePreview> items;
  final double netGainLossYer;

  const FxRevaluationPreview({
    required this.valuationDate,
    required this.closingRatesToYer,
    required this.items,
    required this.netGainLossYer,
  });

  bool get hasAdjustments => items.isNotEmpty;
}

class FxRevaluationService {
  final AccountingService engine;

  const FxRevaluationService({required this.engine});

  /// معاينة فروقات إعادة التقييم وفق معيار IAS 21 لكل حساب بعملة أجنبية
  FxRevaluationPreview previewRevaluation({
    required List<AccountNode> accounts,
    required List<JournalEntry> entries,
    required Map<AppCurrency, double> closingRatesToYer,
    required DateTime valuationDate,
    Set<String>? monetaryAccountIds,
  }) {
    final foreignNetByAccAndCurr = <String, Map<AppCurrency, double>>{};
    final yerNetByAccAndCurr = <String, Map<AppCurrency, double>>{};

    for (final entry in entries) {
      if (entry.status != EntryStatus.posted &&
          entry.status != EntryStatus.locked &&
          entry.status != EntryStatus.reversed) {
        continue;
      }
      if (entry.date.isAfter(valuationDate)) continue;

      for (final line in entry.lines) {
        if (line.currency == AppCurrency.yer) continue;
        if (monetaryAccountIds != null &&
            !monetaryAccountIds.contains(line.accountId)) {
          continue;
        }

        final foreignDelta = FinancialMath.roundMoney(
          line.debitForeign - line.creditForeign,
        );
        final yerDelta = FinancialMath.roundMoney(
          line.debitYer - line.creditYer,
        );

        final fMap = foreignNetByAccAndCurr.putIfAbsent(
          line.accountId,
          () => <AppCurrency, double>{},
        );
        fMap[line.currency] = FinancialMath.roundMoney(
          (fMap[line.currency] ?? 0.0) + foreignDelta,
        );

        final yMap = yerNetByAccAndCurr.putIfAbsent(
          line.accountId,
          () => <AppCurrency, double>{},
        );
        yMap[line.currency] = FinancialMath.roundMoney(
          (yMap[line.currency] ?? 0.0) + yerDelta,
        );
      }
    }

    final accountsById = {for (final a in accounts) a.id: a};
    final previews = <FxRevaluationLinePreview>[];
    var totalNetGainLoss = 0.0;

    for (final entry in foreignNetByAccAndCurr.entries) {
      final account = accountsById[entry.key];
      if (account == null || !account.isActive || !account.allowsDirectPosting) {
        continue;
      }

      for (final currEntry in entry.value.entries) {
        final currency = currEntry.key;
        final closingRate = closingRatesToYer[currency];
        if (closingRate == null || !FinancialMath.isFinitePositive(closingRate)) {
          continue;
        }

        final foreignBal = FinancialMath.roundMoney(currEntry.value);
        if (FinancialMath.isZero(foreignBal)) continue;

        final carryingYer = FinancialMath.roundMoney(
          yerNetByAccAndCurr[account.id]?[currency] ?? 0.0,
        );
        final revaluedYer = FinancialMath.roundMoney(foreignBal * closingRate);
        final gainLossYer = FinancialMath.roundMoney(revaluedYer - carryingYer);

        if (FinancialMath.isZero(gainLossYer)) continue;

        previews.add(
          FxRevaluationLinePreview(
            accountId: account.id,
            accountName: account.name,
            currency: currency,
            foreignBalance: foreignBal,
            carryingAmountYer: carryingYer,
            revaluedAmountYer: revaluedYer,
            unrealizedGainLossYer: gainLossYer,
          ),
        );
        totalNetGainLoss = FinancialMath.roundMoney(
          totalNetGainLoss + gainLossYer,
        );
      }
    }

    return FxRevaluationPreview(
      valuationDate: valuationDate,
      closingRatesToYer: Map.unmodifiable(closingRatesToYer),
      items: List.unmodifiable(previews),
      netGainLossYer: totalNetGainLoss,
    );
  }

  /// توليد قيد تسوية فروقات الصرف وفق IAS 21 وترحيله عبر المحرك المحاسبي
  AccountingResult<JournalEntry> buildAndPostRevaluationEntry({
    required FxRevaluationPreview preview,
    required AccountNode fxGainLossAccount,
    required Map<String, AccountNode> accountsById,
    required String referenceNumber,
    required String actorId,
    required String actorName,
    required UserRole actorRole,
  }) {
    if (actorRole != UserRole.owner) {
      return AccountingResult.failure(
        'ترحيل قيود إعادة تقييم فروقات الصرف (IAS 21) متاح لمالك النظام فقط.',
        errorCode: 'UNAUTHORIZED_OWNER_ONLY',
      );
    }
    if (!preview.hasAdjustments) {
      return AccountingResult.failure(
        'لا توجد فروقات تقييم عملات أجنبية تستدعي قيد تسوية.',
        errorCode: 'NO_FX_DIFFERENCES',
      );
    }
    if (!fxGainLossAccount.isActive || !fxGainLossAccount.allowsDirectPosting) {
      return AccountingResult.failure(
        'حساب فروقات أسعار الصرف المحدد غير نشط أو تجميعي.',
        errorCode: 'INVALID_FX_ACCOUNT',
      );
    }

    final lines = <JournalLine>[];

    for (final item in preview.items) {
      final diff = item.unrealizedGainLossYer;
      if (FinancialMath.isZero(diff)) continue;

      if (diff > 0) {
        // ربح تقييم غير محقق: زيادة القيمة الدفترية بالريال اليمني مقابل إيراد/ربح فروقات صرف
        lines.add(
          JournalLine(
            accountId: item.accountId,
            accountName: item.accountName,
            debitForeign: diff,
            creditForeign: 0.0,
            currency: AppCurrency.yer,
            exchangeRateToYer: 1.0,
            lineMemo:
                'إعادة تقييم IAS 21 (${item.currency.code}) رصيد ${item.foreignBalance.toStringAsFixed(2)}',
          ),
        );
        lines.add(
          JournalLine(
            accountId: fxGainLossAccount.id,
            accountName: fxGainLossAccount.name,
            debitForeign: 0.0,
            creditForeign: diff,
            currency: AppCurrency.yer,
            exchangeRateToYer: 1.0,
            lineMemo: 'ربح تقييم عملة (${item.currency.code}) - ${item.accountName}',
          ),
        );
      } else {
        // خسارة تقييم غير محققة: إثبات مصروف/خسارة فروقات صرف مقابل تخفيض القيمة الدفترية
        final lossAmount = diff.abs();
        lines.add(
          JournalLine(
            accountId: fxGainLossAccount.id,
            accountName: fxGainLossAccount.name,
            debitForeign: lossAmount,
            creditForeign: 0.0,
            currency: AppCurrency.yer,
            exchangeRateToYer: 1.0,
            lineMemo: 'خسارة تقييم عملة (${item.currency.code}) - ${item.accountName}',
          ),
        );
        lines.add(
          JournalLine(
            accountId: item.accountId,
            accountName: item.accountName,
            debitForeign: 0.0,
            creditForeign: lossAmount,
            currency: AppCurrency.yer,
            exchangeRateToYer: 1.0,
            lineMemo:
                'تخفيض تقييم IAS 21 (${item.currency.code}) رصيد ${item.foreignBalance.toStringAsFixed(2)}',
          ),
        );
      }
    }

    final draft = JournalEntry(
      id: MonotonicIdGenerator.next('FXR'),
      referenceNumber: referenceNumber.trim().isNotEmpty
          ? referenceNumber.trim()
          : 'FX-${preview.valuationDate.year}${preview.valuationDate.month.toString().padLeft(2, '0')}',
      date: preview.valuationDate,
      voucherType: VoucherType.fxAdjustment,
      description:
          'قيد إعادة تقييم العملات الأجنبية وفق معيار IAS 21 بتاريخ ${preview.valuationDate.toIso8601String().split('T').first}',
      lines: lines,
      status: EntryStatus.draft,
      createdBy: actorName,
      createdAt: DateTime.now().toUtc(),
      fxDifferenceYer: preview.netGainLossYer,
    );

    return engine.postJournalEntry(
      entry: draft,
      accountsById: accountsById,
      actorId: actorId,
      actorName: actorName,
      actorRole: actorRole,
    );
  }
}
