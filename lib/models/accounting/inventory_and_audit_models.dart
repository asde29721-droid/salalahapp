import 'package:salalahapp/core/financial_core.dart';
import 'accounting_enums.dart';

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
        AccountingParsers.parseDouble(map['quantityOnHand'], fallback: 0.0),
      ),
      weightedAvgCostYer: FinancialMath.roundMoney(
        AccountingParsers.parseDouble(map['weightedAvgCostYer'], fallback: 0.0),
      ),
      salePriceYer: FinancialMath.roundMoney(
        AccountingParsers.parseDouble(map['salePriceYer'], fallback: 0.0),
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
      timestamp: AccountingParsers.parseDateTime(map['timestamp']),
      actorId: (map['actorId'] ?? '').toString(),
      actorName: (map['actorName'] ?? '').toString(),
      actorRole: AccountingParsers.parseEnumByName(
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
