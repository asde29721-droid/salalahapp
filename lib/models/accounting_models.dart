import 'package:salalahapp/core/financial_core.dart';

enum AppCurrency {
  yer('YER', 'الريال اليمني', 'Yemeni Rial', 'Rial yéménite', 'ر.ي'),
  sar('SAR', 'الريال السعودي', 'Saudi Riyal', 'Riyal saoudien', 'ر.س'),
  usd('USD', 'الدولار الأمريكي', 'US Dollar', 'Dollar américain', '\$'),
  aed('AED', 'الدرهم الإماراتي', 'UAE Dirham', 'Dirham des ÉAU', 'د.إ'),
  eur('EUR', 'اليورو', 'Euro', 'Euro', '€');

  final String code;
  final String arabicName;
  final String englishName;
  final String frenchName;
  final String symbol;

  const AppCurrency(
    this.code,
    this.arabicName,
    this.englishName,
    this.frenchName,
    this.symbol,
  );

  static const List<AppCurrency> primaryCurrencies = [yer, sar, usd];

  String localizedName(String languageCode) {
    switch (languageCode.toLowerCase()) {
      case 'en':
        return englishName;
      case 'fr':
        return frenchName;
      default:
        return arabicName;
    }
  }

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
  expense;

  String localizedName(String languageCode) {
    final lang = languageCode.toLowerCase();
    if (lang == 'en') {
      const names = ['Assets', 'Liabilities', 'Equity', 'Revenue', 'Expenses'];
      return names[index];
    }
    if (lang == 'fr') {
      const names = [
        'Actifs',
        'Passifs',
        'Capitaux propres',
        'Produits',
        'Charges',
      ];
      return names[index];
    }
    const names = [
      'الأصول',
      'الالتزامات',
      'حقوق الملكية',
      'الإيرادات',
      'المصروفات',
    ];
    return names[index];
  }
}

enum NormalBalance { debit, credit }

enum UserRole { owner, employee }

enum EntryStatus { draft, posted, locked, reversed }

enum VoucherType {
  journal,
  receipt,
  payment,
  inventoryPurchase,
  inventorySale,
  reversal,
  fxAdjustment,
}

double _parseDouble(dynamic value, {double fallback = 0.0}) {
  if (value == null) return fallback;
  if (value is num) {
    final parsed = value.toDouble();
    return parsed.isFinite ? parsed : fallback;
  }
  if (value is String) {
    final parsed = double.tryParse(value.trim());
    if (parsed != null && parsed.isFinite) return parsed;
  }
  return fallback;
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num && value.isFinite) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

bool _parseBool(dynamic value, {bool fallback = true}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.trim().toLowerCase();
    if (lower == 'true' || lower == '1') return true;
    if (lower == 'false' || lower == '0') return false;
  }
  return fallback;
}

DateTime _parseDateTime(dynamic value, {DateTime? fallback}) {
  final defaultDate = fallback ?? DateTime.now();
  if (value == null) return defaultDate;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? defaultDate;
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

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

class AccountNode {
  final String id;
  final String code;
  final String name;
  final int level;
  final String? parentId;
  final AccountType type;
  final NormalBalance normalBalance;
  final AppCurrency currency;
  final bool allowsDirectPosting;
  final bool isActive;
  final String? costCenterId;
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
    this.isActive = true,
    this.costCenterId,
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
    bool? isActive,
    String? costCenterId,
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
      isActive: isActive ?? this.isActive,
      costCenterId: costCenterId ?? this.costCenterId,
      openingBalanceYer: openingBalanceYer ?? this.openingBalanceYer,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'code': code,
        'name': name,
        'level': level,
        'parentId': parentId,
        'type': type.name,
        'normalBalance': normalBalance.name,
        'currencyCode': currency.code,
        'allowsDirectPosting': allowsDirectPosting,
        'isActive': isActive,
        'costCenterId': costCenterId,
        'openingBalanceYer': FinancialMath.roundMoney(openingBalanceYer),
      };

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
      allowsDirectPosting:
          _parseBool(map['allowsDirectPosting'], fallback: false),
      isActive: _parseBool(map['isActive'], fallback: true),
      costCenterId: map['costCenterId']?.toString(),
      openingBalanceYer: FinancialMath.roundMoney(
        _parseDouble(map['openingBalanceYer'], fallback: 0.0),
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountNode &&
          other.id == id &&
          other.code == code &&
          other.name == name &&
          other.level == level &&
          other.parentId == parentId &&
          other.type == type &&
          other.normalBalance == normalBalance &&
          other.currency == currency &&
          other.allowsDirectPosting == allowsDirectPosting &&
          other.isActive == isActive &&
          other.costCenterId == costCenterId &&
          other.openingBalanceYer == openingBalanceYer);

  @override
  int get hashCode => Object.hash(
        id,
        code,
        name,
        level,
        parentId,
        type,
        normalBalance,
        currency,
        allowsDirectPosting,
        isActive,
        costCenterId,
        openingBalanceYer,
      );
}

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
        _parseDouble(map['debitForeign'], fallback: 0.0),
      ),
      creditForeign: FinancialMath.roundMoney(
        _parseDouble(map['creditForeign'], fallback: 0.0),
      ),
      currency: AppCurrency.fromCode(map['currencyCode'] ?? map['currency']),
      exchangeRateToYer: FinancialMath.roundRate(
        _parseDouble(map['exchangeRateToYer'], fallback: 1.0),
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
      date: _parseDateTime(map['date']),
      voucherType: _parseEnumByName(
        VoucherType.values,
        map['voucherType'],
        VoucherType.journal,
      ),
      description: (map['description'] ?? '').toString(),
      documentRef: map['documentRef']?.toString(),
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
      reversedByEntryId: map['reversedByEntryId']?.toString(),
      fxDifferenceYer: FinancialMath.roundMoney(
        _parseDouble(map['fxDifferenceYer'], fallback: 0.0),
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
          _listEquals(other.lines, lines) &&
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

  double get totalStockValueYer =>
      FinancialMath.roundMoney(quantityOnHand * weightedAvgCostYer);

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

  Map<String, dynamic> toMap() => {
        'id': id,
        'sku': sku,
        'name': name,
        'unit': unit,
        'quantityOnHand': FinancialMath.roundQuantity(quantityOnHand),
        'weightedAvgCostYer': FinancialMath.roundMoney(weightedAvgCostYer),
        'salePriceYer': FinancialMath.roundMoney(salePriceYer),
        'preferredCurrencyCode': preferredCurrency.code,
      };

  factory InventoryItem.fromMap(Map<String, dynamic> map, {String? docId}) {
    final parsedUnit = (map['unit'] ?? '').toString().trim();
    return InventoryItem(
      id: (map['id'] ?? docId ?? '').toString(),
      sku: (map['sku'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      unit: parsedUnit.isEmpty ? 'وحدة' : parsedUnit,
      quantityOnHand: FinancialMath.roundQuantity(
        _parseDouble(map['quantityOnHand'], fallback: 0.0),
      ),
      weightedAvgCostYer: FinancialMath.roundMoney(
        _parseDouble(map['weightedAvgCostYer'], fallback: 0.0),
      ),
      salePriceYer: FinancialMath.roundMoney(
        _parseDouble(map['salePriceYer'], fallback: 0.0),
      ),
      preferredCurrency: AppCurrency.fromCode(
        map['preferredCurrencyCode'] ?? map['preferredCurrency'],
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InventoryItem &&
          other.id == id &&
          other.sku == sku &&
          other.name == name &&
          other.unit == unit &&
          other.quantityOnHand == quantityOnHand &&
          other.weightedAvgCostYer == weightedAvgCostYer &&
          other.salePriceYer == salePriceYer &&
          other.preferredCurrency == preferredCurrency);

  @override
  int get hashCode => Object.hash(
        id,
        sku,
        name,
        unit,
        quantityOnHand,
        weightedAvgCostYer,
        salePriceYer,
        preferredCurrency,
      );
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
  final String? previousHash;
  final String? entryHash;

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
    this.previousHash,
    this.entryHash,
  });

  AuditLogRecord copyWith({
    String? id,
    DateTime? timestamp,
    String? actorId,
    String? actorName,
    UserRole? actorRole,
    String? action,
    String? entityType,
    String? entityId,
    String? details,
    String? previousHash,
    String? entryHash,
  }) {
    return AuditLogRecord(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      actorId: actorId ?? this.actorId,
      actorName: actorName ?? this.actorName,
      actorRole: actorRole ?? this.actorRole,
      action: action ?? this.action,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      details: details ?? this.details,
      previousHash: previousHash ?? this.previousHash,
      entryHash: entryHash ?? this.entryHash,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'timestamp': timestamp.toUtc().toIso8601String(),
        'actorId': actorId,
        'actorName': actorName,
        'actorRole': actorRole.name,
        'action': action,
        'entityType': entityType,
        'entityId': entityId,
        'details': details,
        'previousHash': previousHash,
        'entryHash': entryHash,
      };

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
      previousHash: map['previousHash']?.toString(),
      entryHash: map['entryHash']?.toString(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuditLogRecord &&
          other.id == id &&
          other.timestamp == timestamp &&
          other.actorId == actorId &&
          other.actorName == actorName &&
          other.actorRole == actorRole &&
          other.action == action &&
          other.entityType == entityType &&
          other.entityId == entityId &&
          other.details == details &&
          other.previousHash == previousHash &&
          other.entryHash == entryHash);

  @override
  int get hashCode => Object.hash(
        id,
        timestamp,
        actorId,
        actorName,
        actorRole,
        action,
        entityType,
        entityId,
        details,
        previousHash,
        entryHash,
      );
}

class AccountingResult<T> {
  final bool isSuccess;
  final T? data;
  final String? errorMessage;
  final String? errorCode;

  const AccountingResult._({
    required this.isSuccess,
    this.data,
    this.errorMessage,
    this.errorCode,
  });

  factory AccountingResult.success(T data) =>
      AccountingResult._(isSuccess: true, data: data);

  factory AccountingResult.failure(String message, {String? errorCode}) =>
      AccountingResult._(
        isSuccess: false,
        errorMessage: message,
        errorCode: errorCode,
      );
}
