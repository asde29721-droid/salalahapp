import 'package:salalahapp/core/financial_core.dart';
import 'accounting_enums.dart';

class JournalLine {
  final String accountId;
  final String accountName;
  final double debitForeign;
  final double creditForeign;
  final AppCurrency currency;
  final double exchangeRateToYer;
  final String? lineMemo;
  final String? costCenterId;

  const JournalLine({
    required this.accountId,
    required this.accountName,
    required this.debitForeign,
    required this.creditForeign,
    required this.currency,
    required this.exchangeRateToYer,
    this.lineMemo,
    this.costCenterId,
  });

  double get debitYer =>
      FinancialMath.roundMoney(debitForeign * exchangeRateToYer);

  double get creditYer =>
      FinancialMath.roundMoney(creditForeign * exchangeRateToYer);

  bool get isValidLine {
    if (!FinancialMath.isFiniteNonNegative(debitForeign) ||
        !FinancialMath.isFiniteNonNegative(creditForeign) ||
        !FinancialMath.isFinitePositive(exchangeRateToYer)) {
      return false;
    }
    return (debitForeign > 0) != (creditForeign > 0);
  }

  JournalLine copyWith({
    String? accountId,
    String? accountName,
    double? debitForeign,
    double? creditForeign,
    AppCurrency? currency,
    double? exchangeRateToYer,
    String? lineMemo,
    String? costCenterId,
  }) {
    return JournalLine(
      accountId: accountId ?? this.accountId,
      accountName: accountName ?? this.accountName,
      debitForeign: debitForeign ?? this.debitForeign,
      creditForeign: creditForeign ?? this.creditForeign,
      currency: currency ?? this.currency,
      exchangeRateToYer: exchangeRateToYer ?? this.exchangeRateToYer,
      lineMemo: lineMemo ?? this.lineMemo,
      costCenterId: costCenterId ?? this.costCenterId,
    );
  }

  Map<String, dynamic> toMap() => {
        'accountId': accountId,
        'accountName': accountName,
        'debitForeign': FinancialMath.roundMoney(debitForeign),
        'creditForeign': FinancialMath.roundMoney(creditForeign),
        'currencyCode': currency.code,
        'exchangeRateToYer': FinancialMath.roundRate(exchangeRateToYer),
        'lineMemo': lineMemo,
        'costCenterId': costCenterId,
      };

  factory JournalLine.fromMap(Map<String, dynamic> map) {
    return JournalLine(
      accountId: (map['accountId'] ?? '').toString(),
      accountName: (map['accountName'] ?? '').toString(),
      debitForeign: FinancialMath.roundMoney(
        AccountingParsers.parseDouble(map['debitForeign'], fallback: 0.0),
      ),
      creditForeign: FinancialMath.roundMoney(
        AccountingParsers.parseDouble(map['creditForeign'], fallback: 0.0),
      ),
      currency: AppCurrency.fromCode(map['currencyCode'] ?? map['currency']),
      exchangeRateToYer: FinancialMath.roundRate(
        AccountingParsers.parseDouble(map['exchangeRateToYer'], fallback: 1.0),
      ),
      lineMemo: map['lineMemo']?.toString(),
      costCenterId: map['costCenterId']?.toString(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JournalLine &&
          other.accountId == accountId &&
          other.accountName == accountName &&
          other.debitForeign == debitForeign &&
          other.creditForeign == creditForeign &&
          other.currency == currency &&
          other.exchangeRateToYer == exchangeRateToYer &&
          other.lineMemo == lineMemo &&
          other.costCenterId == costCenterId);

  @override
  int get hashCode => Object.hash(
        accountId,
        accountName,
        debitForeign,
        creditForeign,
        currency,
        exchangeRateToYer,
        lineMemo,
        costCenterId,
      );
}

class JournalEntry {
  final String id;
  final String referenceNumber;
  final DateTime date;
  final VoucherType voucherType;
  final String description;
  final String? documentRef;
  final List<JournalLine> lines;
  final EntryStatus status;
  final String createdBy;
  final DateTime createdAt;
  final String? postedBy;
  final DateTime? postedAt;
  final String? reversalOfEntryId;
  final String? reversedByEntryId;
  final double fxDifferenceYer;

  const JournalEntry({
    required this.id,
    required this.referenceNumber,
    required this.date,
    required this.voucherType,
    required this.description,
    this.documentRef,
    required this.lines,
    required this.status,
    required this.createdBy,
    required this.createdAt,
    this.postedBy,
    this.postedAt,
    this.reversalOfEntryId,
    this.reversedByEntryId,
    this.fxDifferenceYer = 0.0,
  });

  double get totalDebitYer => FinancialMath.roundMoney(
        lines.fold(0.0, (sum, line) => sum + line.debitYer),
      );

  double get totalCreditYer => FinancialMath.roundMoney(
        lines.fold(0.0, (sum, line) => sum + line.creditYer),
      );

  double get imbalanceYer =>
      FinancialMath.roundMoney((totalDebitYer - totalCreditYer).abs());

  bool get isBalancedYer =>
      FinancialMath.isBalanced(totalDebitYer, totalCreditYer);

  JournalEntry copyWith({
    String? id,
    String? referenceNumber,
    DateTime? date,
    VoucherType? voucherType,
    String? description,
    String? documentRef,
    List<JournalLine>? lines,
    EntryStatus? status,
    String? createdBy,
    DateTime? createdAt,
    String? postedBy,
    DateTime? postedAt,
    String? reversalOfEntryId,
    String? reversedByEntryId,
    double? fxDifferenceYer,
  }) {
    return JournalEntry(
      id: id ?? this.id,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      date: date ?? this.date,
      voucherType: voucherType ?? this.voucherType,
      description: description ?? this.description,
      documentRef: documentRef ?? this.documentRef,
      lines: lines ?? this.lines,
      status: status ?? this.status,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      postedBy: postedBy ?? this.postedBy,
      postedAt: postedAt ?? this.postedAt,
      reversalOfEntryId: reversalOfEntryId ?? this.reversalOfEntryId,
      reversedByEntryId: reversedByEntryId ?? this.reversedByEntryId,
      fxDifferenceYer: fxDifferenceYer ?? this.fxDifferenceYer,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'referenceNumber': referenceNumber,
        'date': date.toIso8601String(),
        'voucherType': voucherType.name,
        'description': description,
        'documentRef': documentRef,
        'lines': lines.map((line) => line.toMap()).toList(),
        'status': status.name,
        'createdBy': createdBy,
        'createdAt': createdAt.toIso8601String(),
        'postedBy': postedBy,
        'postedAt': postedAt?.toIso8601String(),
        'reversalOfEntryId': reversalOfEntryId,
        'reversedByEntryId': reversedByEntryId,
        'fxDifferenceYer': FinancialMath.roundMoney(fxDifferenceYer),
      };

  factory JournalEntry.fromMap(Map<String, dynamic> map, {String? docId}) {
    final rawLines = map['lines'];
    final parsedLines = <JournalLine>[];
    if (rawLines is List) {
      for (final item in rawLines) {
        if (item is Map) {
          parsedLines.add(JournalLine.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }

    return JournalEntry(
      id: (map['id'] ?? docId ?? '').toString(),
      referenceNumber: (map['referenceNumber'] ?? '').toString(),
      date: AccountingParsers.parseDateTime(map['date']),
      voucherType: AccountingParsers.parseEnumByName(
        VoucherType.values,
        map['voucherType'],
        VoucherType.journal,
      ),
      description: (map['description'] ?? '').toString(),
      documentRef: map['documentRef']?.toString(),
      lines: parsedLines,
      status: AccountingParsers.parseEnumByName(
        EntryStatus.values,
        map['status'],
        EntryStatus.draft,
      ),
      createdBy: (map['createdBy'] ?? '').toString(),
      createdAt: AccountingParsers.parseDateTime(map['createdAt']),
      postedBy: map['postedBy']?.toString(),
      postedAt: AccountingParsers.parseNullableDateTime(map['postedAt']),
      reversalOfEntryId: map['reversalOfEntryId']?.toString(),
      reversedByEntryId: map['reversedByEntryId']?.toString(),
      fxDifferenceYer: FinancialMath.roundMoney(
        AccountingParsers.parseDouble(map['fxDifferenceYer'], fallback: 0.0),
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JournalEntry &&
          other.id == id &&
          other.referenceNumber == referenceNumber &&
          other.date == date &&
          other.voucherType == voucherType &&
          other.description == description &&
          other.documentRef == documentRef &&
          AccountingParsers.listEquals(other.lines, lines) &&
          other.status == status &&
          other.createdBy == createdBy &&
          other.createdAt == createdAt &&
          other.postedBy == postedBy &&
          other.postedAt == postedAt &&
          other.reversalOfEntryId == reversalOfEntryId &&
          other.reversedByEntryId == reversedByEntryId &&
          other.fxDifferenceYer == fxDifferenceYer);

  @override
  int get hashCode => Object.hash(
        id,
        referenceNumber,
        date,
        voucherType,
        description,
        documentRef,
        Object.hashAll(lines),
        status,
        createdBy,
        createdAt,
        postedBy,
        postedAt,
        reversalOfEntryId,
        reversedByEntryId,
        fxDifferenceYer,
      );
}
