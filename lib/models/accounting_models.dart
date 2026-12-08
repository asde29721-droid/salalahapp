enum AppCurrency {
  yer, // العملة الأساسية: الريال اليمني
  usd, // الدولار الأمريكي
  eur, // اليورو
  aed, // الدرهم الإماراتي
  sar, // الريال السعودي
}

extension AppCurrencyExtension on AppCurrency {
  String get code {
    switch (this) {
      case AppCurrency.yer:
        return 'YER';
      case AppCurrency.usd:
        return 'USD';
      case AppCurrency.eur:
        return 'EUR';
      case AppCurrency.aed:
        return 'AED';
      case AppCurrency.sar:
        return 'SAR';
    }
  }

  String get arabicName {
    switch (this) {
      case AppCurrency.yer:
        return 'ريال يمني';
      case AppCurrency.usd:
        return 'دولار أمريكي';
      case AppCurrency.eur:
        return 'يورو';
      case AppCurrency.aed:
        return 'درهم إماراتي';
      case AppCurrency.sar:
        return 'ريال سعودي';
    }
  }

  String get symbol {
    switch (this) {
      case AppCurrency.yer:
        return 'ر.ي';
      case AppCurrency.usd:
        return '\$';
      case AppCurrency.eur:
        return '€';
      case AppCurrency.aed:
        return 'د.إ';
      case AppCurrency.sar:
        return 'ر.س';
    }
  }
}

enum UserRole {
  owner,    // مالك النظام (صلاحيات كاملة + إقفال فترات + إدارة الصلاحيات)
  employee, // موظف (صلاحيات محددة حسب الدور)
}

enum AccountType {
  asset,     // أصول
  liability, // التزامات / خصوم
  equity,    // حقوق ملكية
  revenue,   // إيرادات
  expense,   // مصروفات
}

enum EntryStatus {
  draft,  // مسودة
  posted, // مرحّل (محمي من الحذف أو التعديل المباشر)
  locked, // مقفل ضمن فترة مالية مغلقة
}

enum VoucherType {
  receipt, // سند قبض
  payment, // سند صرف
  journal, // قيد يومية عام
}

class AccountNode {
  final String id;
  final String code;
  final String name;
  final int level; // من 1 إلى 5
  final String? parentId;
  final AccountType type;
  final AppCurrency currency;
  final bool allowsDirectPosting; // هل يقبل حركة مباشرة أم تجميعي فقط

  const AccountNode({
    required this.id,
    required this.code,
    required this.name,
    required this.level,
    this.parentId,
    required this.type,
    this.currency = AppCurrency.yer,
    this.allowsDirectPosting = true,
  });
}

class JournalLine {
  final String accountId;
  final String accountName;
  final double debitForeign;  // مدين بالعملة المختارة للحركة
  final double creditForeign; // دائن بالعملة المختارة للحركة
  final AppCurrency currency;
  final double exchangeRateToYer; // سعر الصرف مقابل الريال اليمني وقت الحركة
  final String? note;

  const JournalLine({
    required this.accountId,
    required this.accountName,
    this.debitForeign = 0.0,
    this.creditForeign = 0.0,
    required this.currency,
    required this.exchangeRateToYer,
    this.note,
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

  const JournalEntry({
    required this.id,
    required this.referenceNumber,
    required this.date,
    required this.voucherType,
    required this.description,
    required this.lines,
    this.status = EntryStatus.draft,
    required this.createdBy,
    required this.createdAt,
  });

  double get totalDebitYer => lines.fold(0.0, (sum, line) => sum + line.debitYer);
  double get totalCreditYer => lines.fold(0.0, (sum, line) => sum + line.creditYer);
  bool get isBalanced => (totalDebitYer - totalCreditYer).abs() < 0.0001;
}

class InventoryItem {
  final String id;
  final String sku;
  final String name;
  final String unit;
  final double quantityOnHand;
  final double weightedAvgCostYer; // المتوسط المرجح للتكلفة بالريال اليمني
  final double salePriceYer;
  final AppCurrency preferredCurrency;

  const InventoryItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.unit,
    this.quantityOnHand = 0.0,
    this.weightedAvgCostYer = 0.0,
    this.salePriceYer = 0.0,
    this.preferredCurrency = AppCurrency.yer,
  });

  double get totalStockValueYer => quantityOnHand * weightedAvgCostYer;
}

class AuditLogRecord {
  final String id;
  final String actorId;
  final String actorName;
  final UserRole actorRole;
  final String action;
  final String entityType;
  final String entityId;
  final DateTime timestamp;
  final String details;

  const AuditLogRecord({
    required this.id,
    required this.actorId,
    required this.actorName,
    required this.actorRole,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.timestamp,
    required this.details,
  });
}
