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

  static AppCurrency fromCode(String? code) {
    final normalized = (code ?? '').trim().toUpperCase();
    for (final currency in AppCurrency.values) {
      if (currency.code == normalized) return currency;
    }
    return AppCurrency.yer;
  }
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

double _parseDouble(dynamic value, {double fallback = 0.0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? fallback;
  return fallback;
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

DateTime _parseDateTime(dynamic value, {DateTime? fallback}) {
  final defaultDate = fallback ?? DateTime.now();
  if (value == null) return defaultDate;
  if (value is DateTime) return value;
  if (value is String) {
    return DateTime.tryParse(value) ?? defaultDate;
  }
  // يدعم كائنات Timestamp من Firestore دون استيراد إضافي
  try {
    final dynamic dateObj = (value as dynamic).toDate();
    if (dateObj is DateTime) return dateObj;
  } catch (_) {}
  return defaultDate;
}

DateTime? _parseNullableDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  try {
    final dynamic dateObj = (value as dynamic).toDate();
    if (dateObj is DateTime) return dateObj;
  } catch (_) {}
  return null;
}

T _parseEnumByName<T extends Enum>(List<T> values, dynamic raw, T fallback) {
  final name = (raw ?? '').toString().trim();
  for (final item in values) {
    if (item.name == name) return item;
  }
  return fallback;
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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'level': level,
      'parentId': parentId,
      'type': type.name,
      'normalBalance': normalBalance.name,
      'currencyCode': currency.code,
      'allowsDirectPosting': allowsDirectPosting,
      'openingBalanceYer': openingBalanceYer,
    };
  }

  factory AccountNode.fromMap(Map<String, dynamic> map, {String? docId}) {
    final parsedType = _parseEnumByName(
      AccountType.values,
      map['type'],
      AccountType.asset,
    );
    final defaultBalance =
        (parsedType == AccountType.asset || parsedType == AccountType.expense)
            ? NormalBalance.debit
            : NormalBalance.credit;

    return AccountNode(
      id: (map['id'] ?? docId ?? '').toString(),
      code: (map['code'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      level: _parseInt(map['level'], fallback: 1).clamp(1, 5),
      parentId: map['parentId']?.toString(),
      type: parsedType,
      normalBalance: _parseEnumByName(
        NormalBalance.values,
        map['normalBalance'],
        defaultBalance,
      ),
      currency: AppCurrency.fromCode(map['currencyCode'] ?? map['currency']),
      allowsDirectPosting: map['allowsDirectPosting'] == true,
      openingBalanceYer: _parseDouble(map['openingBalanceYer'], fallback: 0.0),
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

  Map<String, dynamic> toMap() {
    return {
      'accountId': accountId,
      'accountName': accountName,
      'debitForeign': debitForeign,
      'creditForeign': creditForeign,
      'currencyCode': currency.code,
      'exchangeRateToYer': exchangeRateToYer,
    };
  }

  factory JournalLine.fromMap(Map<String, dynamic> map) {
    return JournalLine(
      accountId: (map['accountId'] ?? '').toString(),
      accountName: (map['accountName'] ?? '').toString(),
      debitForeign: _parseDouble(map['debitForeign'], fallback: 0.0),
      creditForeign: _parseDouble(map['creditForeign'], fallback: 0.0),
      currency: AppCurrency.fromCode(map['currencyCode'] ?? map['currency']),
      exchangeRateToYer: _parseDouble(map['exchangeRateToYer'], fallback: 1.0),
    );
  }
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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'referenceNumber': referenceNumber,
      'date': date.toIso8601String(),
      'voucherType': voucherType.name,
      'description': description,
      'lines': lines.map((line) => line.toMap()).toList(),
      'status': status.name,
      'createdBy': createdBy,
      'createdAt': createdAt.toIso8601String(),
      'postedBy': postedBy,
      'postedAt': postedAt?.toIso8601String(),
      'reversalOfEntryId': reversalOfEntryId,
      'fxDifferenceYer': fxDifferenceYer,
    };
  }

  factory JournalEntry.fromMap(Map<String, dynamic> map, {String? docId}) {
    final rawLines = map['lines'];
    final parsedLines = rawLines is List
        ? rawLines
            .whereType()
            .map((item) => JournalLine.fromMap(Map<String, dynamic>.from(item)))
            .toList()
        : <JournalLine>[];

    return JournalEntry(
      id: (map['id'] ?? docId ?? '').toString(),
      referenceNumber: (map['referenceNumber'] ?? '').toString(),
      date: _parseDateTime(map['date']),
      voucherType: _parseEnumByName(
        VoucherType.values,
        map['voucherType'],
        VoucherType.journal,
      ),
      description: (map['description'] ?? '').toString(),
      lines: parsedLines,
      status: _parseEnumByName(
        EntryStatus.values,
        map['status'],
        EntryStatus.draft,
      ),
      createdBy: (map['createdBy'] ?? '').toString(),
      createdAt: _parseDateTime(map['createdAt']),
      postedBy: map['postedBy']?.toString(),
      postedAt: _parseNullableDateTime(map['postedAt']),
      reversalOfEntryId: map['reversalOfEntryId']?.toString(),
      fxDifferenceYer: _parseDouble(map['fxDifferenceYer'], fallback: 0.0),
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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sku': sku,
      'name': name,
      'unit': unit,
      'quantityOnHand': quantityOnHand,
      'weightedAvgCostYer': weightedAvgCostYer,
      'salePriceYer': salePriceYer,
      'preferredCurrencyCode': preferredCurrency.code,
    };
  }

  factory InventoryItem.fromMap(Map<String, dynamic> map, {String? docId}) {
    return InventoryItem(
      id: (map['id'] ?? docId ?? '').toString(),
      sku: (map['sku'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      unit: (map['unit'] ?? 'وحدة').toString(),
      quantityOnHand: _parseDouble(map['quantityOnHand'], fallback: 0.0),
      weightedAvgCostYer: _parseDouble(map['weightedAvgCostYer'], fallback: 0.0),
      salePriceYer: _parseDouble(map['salePriceYer'], fallback: 0.0),
      preferredCurrency: AppCurrency.fromCode(
        map['preferredCurrencyCode'] ?? map['preferredCurrency'],
      ),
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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'actorId': actorId,
      'actorName': actorName,
      'actorRole': actorRole.name,
      'action': action,
      'entityType': entityType,
      'entityId': entityId,
      'details': details,
    };
  }

  factory AuditLogRecord.fromMap(Map<String, dynamic> map, {String? docId}) {
    return AuditLogRecord(
      id: (map['id'] ?? docId ?? '').toString(),
      timestamp: _parseDateTime(map['timestamp']),
      actorId: (map['actorId'] ?? '').toString(),
      actorName: (map['actorName'] ?? '').toString(),
      actorRole: _parseEnumByName(
        UserRole.values,
        map['actorRole'],
        UserRole.employee,
      ),
      action: (map['action'] ?? '').toString(),
      entityType: (map['entityType'] ?? '').toString(),
      entityId: (map['entityId'] ?? '').toString(),
      details: (map['details'] ?? '').toString(),
    );
  }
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
