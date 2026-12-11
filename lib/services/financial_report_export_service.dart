import 'package:salalahapp/models/accounting_models.dart';
import 'package:salalahapp/services/accounting_service.dart';

class FinancialReportExportService {
  const FinancialReportExportService();

  String _escapeCsv(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  String _accountTypeArabic(AccountType type) {
    switch (type) {
      case AccountType.asset:
        return 'أصول';
      case AccountType.liability:
        return 'التزامات';
      case AccountType.equity:
        return 'حقوق ملكية';
      case AccountType.revenue:
        return 'إيرادات';
      case AccountType.expense:
        return 'مصروفات';
    }
  }

  /// استخراج ميزان المراجعة بصيغة CSV متوافقة مع Excel واللغة العربية (UTF-8 BOM)
  String buildTrialBalanceCsv({
    required String companyName,
    required AppCurrency currency,
    required FinancialSnapshot snapshot,
    required double Function(double yerAmount) convertFromYer,
  }) {
    final buf = StringBuffer('\uFEFF');
    final dateStr = DateTime.now().toIso8601String().split('T').first;

    buf.writeln(
      '${_escapeCsv('ميزان المراجعة المعتمد (IFRS / IAS 1)')},${_escapeCsv(companyName)},${_escapeCsv('العملة: ${currency.code}')},${_escapeCsv('التاريخ: $dateStr')}',
    );
    buf.writeln(
      '${_escapeCsv('معرّف الحساب')},${_escapeCsv('اسم الحساب')},${_escapeCsv('التصنيف المحاسبي')},${_escapeCsv('إجمالي المدين')},${_escapeCsv('إجمالي الدائن')},${_escapeCsv('صافي الرصيد')}',
    );

    for (final row in snapshot.accountBalances) {
      if (row.isRollup) continue;
      final d = convertFromYer(row.debitTotalYer).toStringAsFixed(2);
      final c = convertFromYer(row.creditTotalYer).toStringAsFixed(2);
      final n = convertFromYer(row.netBalanceYer).toStringAsFixed(2);
      buf.writeln(
        '${_escapeCsv(row.account.id)},${_escapeCsv(row.account.name)},${_escapeCsv(_accountTypeArabic(row.account.type))},$d,$c,$n',
      );
    }

    final totalD = convertFromYer(snapshot.trialBalanceDebitYer).toStringAsFixed(2);
    final totalC = convertFromYer(snapshot.trialBalanceCreditYer).toStringAsFixed(2);
    final status = snapshot.isTrialBalanceBalanced ? 'متوازن' : 'غير متوازن';
    buf.writeln(
      '${_escapeCsv('الإجمالي')},${_escapeCsv('حالة الميزان: $status')},,$totalD,$totalC,',
    );

    return buf.toString();
  }

  /// استخراج قائمة الدخل الشامل بصيغة CSV متوافقة مع Excel
  String buildIncomeStatementCsv({
    required String companyName,
    required AppCurrency currency,
    required FinancialSnapshot snapshot,
    required double Function(double yerAmount) convertFromYer,
  }) {
    final buf = StringBuffer('\uFEFF');
    final dateStr = DateTime.now().toIso8601String().split('T').first;

    buf.writeln(
      '${_escapeCsv('قائمة الدخل الشامل (IAS 1)')},${_escapeCsv(companyName)},${_escapeCsv('العملة: ${currency.code}')},${_escapeCsv('التاريخ: $dateStr')}',
    );
    buf.writeln('${_escapeCsv('البند المحاسبي')},${_escapeCsv('المبلغ (${currency.code})')}');
    buf.writeln(
      '${_escapeCsv('إجمالي الإيرادات')},${convertFromYer(snapshot.totalRevenueYer).toStringAsFixed(2)}',
    );
    buf.writeln(
      '${_escapeCsv('إجمالي المصروفات')},${convertFromYer(snapshot.totalExpensesYer).toStringAsFixed(2)}',
    );
    buf.writeln(
      '${_escapeCsv('صافي الربح / (الخسارة)')},${convertFromYer(snapshot.netIncomeYer).toStringAsFixed(2)}',
    );

    return buf.toString();
  }

  /// استخراج قائمة المركز المالي (الميزانية العمومية) بصيغة CSV متوافقة مع Excel
  String buildBalanceSheetCsv({
    required String companyName,
    required AppCurrency currency,
    required FinancialSnapshot snapshot,
    required double Function(double yerAmount) convertFromYer,
  }) {
    final buf = StringBuffer('\uFEFF');
    final dateStr = DateTime.now().toIso8601String().split('T').first;

    buf.writeln(
      '${_escapeCsv('قائمة المركز المالي (IAS 1)')},${_escapeCsv(companyName)},${_escapeCsv('العملة: ${currency.code}')},${_escapeCsv('التاريخ: $dateStr')}',
    );
    buf.writeln('${_escapeCsv('البند المحاسبي')},${_escapeCsv('المبلغ (${currency.code})')}');
    buf.writeln(
      '${_escapeCsv('إجمالي الأصول')},${convertFromYer(snapshot.totalAssetsYer).toStringAsFixed(2)}',
    );
    buf.writeln(
      '${_escapeCsv('إجمالي الالتزامات')},${convertFromYer(snapshot.totalLiabilitiesYer).toStringAsFixed(2)}',
    );
    buf.writeln(
      '${_escapeCsv('إجمالي حقوق الملكية (شاملة صافي الدخل)')},${convertFromYer(snapshot.totalEquityYer).toStringAsFixed(2)}',
    );
    buf.writeln(
      '${_escapeCsv('إجمالي الالتزامات وحقوق الملكية')},${convertFromYer(snapshot.totalLiabilitiesYer + snapshot.totalEquityYer).toStringAsFixed(2)}',
    );

    return buf.toString();
  }
}
