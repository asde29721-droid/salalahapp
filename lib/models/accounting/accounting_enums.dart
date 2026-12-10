enum AppCurrency {
  yer('YER', 'الريال اليمني', 'Yemeni Rial', 'Rial yéménite', 'ر.ي'),
  sar('SAR', 'الريال السعودي', 'Saudi Riyal', 'Riyal saoudien', 'ر.س'),
  usd('USD', 'الدولار الأمريكي', 'US Dollar', 'Dollar américain', '\$'),
  eur('EUR', 'اليورو', 'Euro', 'Euro', '€'),
  aed('AED', 'الدرهم الإماراتي', 'UAE Dirham', 'Dirham des ÉAU', 'د.إ');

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

  /// العملات الرئيسية الأربعة المعتمدة في صلالة للمحاسبة
  static const List<AppCurrency> primaryCurrencies = [yer, sar, usd, eur];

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

class AccountingParsers {
  static double parseDouble(dynamic value, {double fallback = 0.0}) {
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

  static int parseInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num && value.isFinite) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  static bool parseBool(dynamic value, {bool fallback = true}) {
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

  static DateTime parseDateTime(dynamic value, {DateTime? fallback}) {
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

  static DateTime? parseNullableDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    try {
      final dynamic dateObj = (value as dynamic).toDate();
      if (dateObj is DateTime) return dateObj;
    } catch (_) {}
    return null;
  }

  static T parseEnumByName<T extends Enum>(
    List<T> values,
    dynamic raw,
    T fallback,
  ) {
    final name = (raw ?? '').toString().trim();
    for (final item in values) {
      if (item.name == name) return item;
    }
    return fallback;
  }

  static bool listEquals<T>(List<T> a, List<T> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
