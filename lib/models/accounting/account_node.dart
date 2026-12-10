import 'package:salalahapp/core/financial_core.dart';
import 'accounting_enums.dart';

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
    final parsedType = AccountingParsers.parseEnumByName(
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
      level: AccountingParsers.parseInt(map['level'], fallback: 1).clamp(1, 5),
      parentId: map['parentId']?.toString(),
      type: parsedType,
      normalBalance: AccountingParsers.parseEnumByName(
        NormalBalance.values,
        map['normalBalance'],
        defaultBalance,
      ),
      currency: AppCurrency.fromCode(map['currencyCode'] ?? map['currency']),
      allowsDirectPosting: AccountingParsers.parseBool(
        map['allowsDirectPosting'],
        fallback: false,
      ),
      isActive: AccountingParsers.parseBool(map['isActive'], fallback: true),
      costCenterId: map['costCenterId']?.toString(),
      openingBalanceYer: FinancialMath.roundMoney(
        AccountingParsers.parseDouble(map['openingBalanceYer'], fallback: 0.0),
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
