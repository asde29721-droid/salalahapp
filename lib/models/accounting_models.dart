enum AppCurrency {
  yer('YER', 'الريال اليمني', 'ر.ي'),
  usd('USD', 'الدولار الأمريكي', '\$'),
  sar('SAR', 'الريال السعودي', 'ر.س'),
  aed('AED', 'الدرهم الإماراتي', 'د.إ'),
  eur('EUR', 'اليورو', '€');

  final String code;
  final String arabicName;
  final String symbol;

  const AppCurrency(this.code, this.arabicName, this.symbol);
}

enum AccountType {
  asset,
  liability,
  equity,
  revenue,
  expense,
}

enum NormalBalance {
  debit,
  credit,
}

enum UserRole {
  owner,
  employee,
}

enum EntryStatus {
  draft,
  posted,
  locked,
  reversed,
}

enum VoucherType {
  journal,
  receipt,
  payment,
  inventoryPurchase,
  inventorySale,
  reversal,
}

class AccountNode {
  final String id;
  final String code;
  final String name;
  final int level; // 1 إلى 5
  final String? parentId;
  final AccountType type;
  final NormalBalance normalBalance;
  final AppCurrency currency;
  final bool allowsDirectPosting;
  final double openingBalanceYer;

  const AccountNode({
    required this.id,
    required this.code,
    required this.name,
    required this.level,
    this.parentId,
    required this.type,
    NormalBalance? normalBalance,
    this.currency = AppCurrency.yer,
    required this.allowsDirectPosting,
    this.openingBalanceYer = 0.0,
  }) : normalBalance = normalBalance ??
            ((type == AccountType.asset || type == AccountType.expense)
                ? NormalBalance.debit
                : NormalBalance.credit);

  AccountNode copyWith({
    String? id,
    String? code,
    String? name,
    int? level,
    String? parentId,
    AccountType? type,
    NormalBalance? normalBalance,
    AppCurrency? currency,
    bool? allowsDirectPosting,
    double? openingBalanceYer,
  }) {
    return AccountNode(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      level: level ?? this.level,
      parentId: parentId ?? this.parentId,
      type: type ?? this.type,
      normalBalance: normalBalance ?? this.normalBalance,
      currency: currency ?? this.currency,
      allowsDirectPosting: allowsDirectPosting ?? this.allowsDirectPosting,
      openingBalanceYer: openingBalanceYer ?? this.openingBalanceYer,
    );
  }
}

class JournalLine {
  final String accountId;
  final String accountName;
  final double debitForeign;
  final double creditForeign;
  final AppCurrency currency;
  final double exchangeRateToYer;

  const JournalLine({
    required this.accountId,
    required this.accountName,
    required this.debitForeign,
    required this.creditForeign,
    required this.currency,
    required this.exchangeRateToYer,
  });

  double get debitYer => debitForeign * exchangeRateToYer;
  double get creditYer => creditForeign * exchangeRateToYer;
}

class JournalEntry {
  final String id;
  final String referenceNumber;
  final DateTime date;
  final VoucherType voucherType;
  final String description;
  final List<JournalLine> lines;
  final EntryStatus status;
  final String createdBy;
  final DateTime createdAt;
  final String? postedBy;
  final DateTime? postedAt;
  final String? reversalOfEntryId;
  final double fxDifferenceYer;

  const JournalEntry({
    required this.id,
    required this.referenceNumber,
    required this.date,
    required this.voucherType,
    required this.description,
    required this.lines,
    required this.status,
    required this.createdBy,
    required this.createdAt,
    this.postedBy,
    this.postedAt,
    this.reversalOfEntryId,
    this.fxDifferenceYer = 0.0,
  });

  double get totalDebitYer =>
      lines.fold(0.0, (sum, line) => sum + line.debitYer);
  double get totalCreditYer =>
      lines.fold(0.0, (sum, line) => sum + line.creditYer);
  bool get isBalancedYer => (totalDebitYer - totalCreditYer).abs() < 0.0001;

  JournalEntry copyWith({
    String? id,
    String? referenceNumber,
    DateTime? date,
    VoucherType? voucherType,
    String? description,
    List<JournalLine>? lines,
    EntryStatus? status,
    String? createdBy,
    DateTime? createdAt,
    String? postedBy,
    DateTime? postedAt,
    String? reversalOfEntryId,
    double? fxDifferenceYer,
  }) {
    return JournalEntry(
      id: id ?? this.id,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      date: date ?? this.date,
      voucherType: voucherType ?? this.voucherType,
      description: description ?? this.description,
      lines: lines ?? this.lines,
      status: status ?? this.status,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      postedBy: postedBy ?? this.postedBy,
      postedAt: postedAt ?? this.postedAt,
      reversalOfEntryId: reversalOfEntryId ?? this.reversalOfEntryId,
      fxDifferenceYer: fxDifferenceYer ?? this.fxDifferenceYer,
    );
  }
}

class InventoryItem {
  final String id;
  final String sku;
  final String name;
  final String unit;
  final double quantityOnHand;
  final double weightedAvgCostYer;
  final double salePriceYer;
  final AppCurrency preferredCurrency;

  const InventoryItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.unit,
    required this.quantityOnHand,
    required this.weightedAvgCostYer,
    required this.salePriceYer,
    required this.preferredCurrency,
  });

  double get totalStockValueYer => quantityOnHand * weightedAvgCostYer;

  InventoryItem copyWith({
    String? id,
    String? sku,
    String? name,
    String? unit,
    double? quantityOnHand,
    double? weightedAvgCostYer,
    double? salePriceYer,
    AppCurrency? preferredCurrency,
  }) {
    return InventoryItem(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      quantityOnHand: quantityOnHand ?? this.quantityOnHand,
      weightedAvgCostYer: weightedAvgCostYer ?? this.weightedAvgCostYer,
      salePriceYer: salePriceYer ?? this.salePriceYer,
      preferredCurrency: preferredCurrency ?? this.preferredCurrency,
    );
  }
}

class AuditLogRecord {
  final String id;
  final DateTime timestamp;
  final String actorId;
  final String actorName;
  final UserRole actorRole;
  final String action;
  final String entityType;
  final String entityId;
  final String details;

  const AuditLogRecord({
    required this.id,
    required this.timestamp,
    required this.actorId,
    required this.actorName,
    required this.actorRole,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.details,
  });
}

class AccountingResult<T> {
  final bool isSuccess;
  final T? data;
  final String? errorMessage;

  const AccountingResult._({
    required this.isSuccess,
    this.data,
    this.errorMessage,
  });

  factory AccountingResult.success(T data) =>
      AccountingResult._(isSuccess: true, data: data);

  factory AccountingResult.failure(String message) =>
      AccountingResult._(isSuccess: false, errorMessage: message);
}
