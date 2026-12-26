enum TransactionType { income, expense }

enum PaymentMethod {
  upi,
  creditCard,
  debitCard,
  bankTransfer,
  cash,
  other,
}

extension PaymentMethodX on PaymentMethod {
  String get wireValue {
    switch (this) {
      case PaymentMethod.upi:
        return 'upi';
      case PaymentMethod.creditCard:
        return 'credit_card';
      case PaymentMethod.debitCard:
        return 'debit_card';
      case PaymentMethod.bankTransfer:
        return 'bank_transfer';
      case PaymentMethod.cash:
        return 'cash';
      case PaymentMethod.other:
        return 'other';
    }
  }

  String get label {
    switch (this) {
      case PaymentMethod.upi:
        return 'UPI / Instant Pay';
      case PaymentMethod.creditCard:
        return 'Credit Card';
      case PaymentMethod.debitCard:
        return 'Debit Card';
      case PaymentMethod.bankTransfer:
        return 'Bank Transfer';
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.other:
        return 'Other';
    }
  }

  static PaymentMethod fromWire(String? value) {
    switch (value) {
      case 'upi':
        return PaymentMethod.upi;
      case 'credit_card':
        return PaymentMethod.creditCard;
      case 'debit_card':
        return PaymentMethod.debitCard;
      case 'bank_transfer':
        return PaymentMethod.bankTransfer;
      case 'cash':
        return PaymentMethod.cash;
      default:
        return PaymentMethod.other;
    }
  }
}

enum TimePeriod { p7d, thisMonth, lastMonth, p3m, thisYear, custom, all }

extension TimePeriodX on TimePeriod {
  String get label {
    switch (this) {
      case TimePeriod.p7d:
        return '7D';
      case TimePeriod.thisMonth:
        return 'This Month';
      case TimePeriod.lastMonth:
        return 'Last Month';
      case TimePeriod.p3m:
        return '3M';
      case TimePeriod.thisYear:
        return 'This Year';
      case TimePeriod.custom:
        return 'Custom';
      case TimePeriod.all:
        return 'All';
    }
  }
}

enum ThemePreference { light, dark, system }

class TransactionModel {
  final String id;
  final String title;
  final double amount;
  final TransactionType type;
  final String categoryId;
  final String date; // YYYY-MM-DD
  final PaymentMethod paymentMethod;
  final String? notes;
  final bool isDemo;
  final String createdAt;
  final String updatedAt;

  const TransactionModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.date,
    required this.paymentMethod,
    this.notes,
    this.isDemo = false,
    required this.createdAt,
    required this.updatedAt,
  });

  TransactionModel copyWith({
    String? id,
    String? title,
    double? amount,
    TransactionType? type,
    String? categoryId,
    String? date,
    PaymentMethod? paymentMethod,
    String? notes,
    bool clearNotes = false,
    bool? isDemo,
    String? createdAt,
    String? updatedAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: clearNotes ? null : (notes ?? this.notes),
      isDemo: isDemo ?? this.isDemo,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'type': type.name,
        'categoryId': categoryId,
        'date': date,
        'paymentMethod': paymentMethod.wireValue,
        'notes': notes,
        'isDemo': isDemo,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      type: json['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      categoryId: json['categoryId']?.toString() ??
          json['category_id']?.toString() ??
          'cat-misc',
      date: json['date']?.toString() ?? '',
      paymentMethod: PaymentMethodX.fromWire(
        json['paymentMethod']?.toString() ?? json['payment_method']?.toString(),
      ),
      notes: json['notes']?.toString() ?? json['description']?.toString(),
      isDemo: (json['isDemo'] ?? json['is_demo'] ?? false) as bool,
      createdAt: json['createdAt']?.toString() ??
          json['created_at']?.toString() ??
          DateTime.now().toIso8601String(),
      updatedAt: json['updatedAt']?.toString() ??
          json['updated_at']?.toString() ??
          DateTime.now().toIso8601String(),
    );
  }
}

class CategoryModel {
  final String id;
  final String name;
  final TransactionType type;
  final String icon;
  final String colorHex;
  final bool isDefault;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.colorHex,
    this.isDefault = false,
  });

  CategoryModel copyWith({
    String? id,
    String? name,
    TransactionType? type,
    String? icon,
    String? colorHex,
    bool? isDefault,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      icon: icon ?? this.icon,
      colorHex: colorHex ?? this.colorHex,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'icon': icon,
        'color': colorHex,
        'isDefault': isDefault,
      };

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      type: json['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      icon: json['icon']?.toString() ?? 'MoreHorizontal',
      colorHex: json['color']?.toString() ?? '#64748b',
      isDefault: (json['isDefault'] ?? json['is_default'] ?? false) as bool,
    );
  }
}

class BudgetModel {
  final String id;
  final String? categoryId;
  final double amount;
  final int month; // 1-12
  final int year;
  final String createdAt;
  final String updatedAt;

  const BudgetModel({
    required this.id,
    this.categoryId,
    required this.amount,
    required this.month,
    required this.year,
    required this.createdAt,
    required this.updatedAt,
  });

  BudgetModel copyWith({
    String? id,
    String? categoryId,
    bool clearCategory = false,
    double? amount,
    int? month,
    int? year,
    String? createdAt,
    String? updatedAt,
  }) {
    return BudgetModel(
      id: id ?? this.id,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      amount: amount ?? this.amount,
      month: month ?? this.month,
      year: year ?? this.year,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'categoryId': categoryId,
        'amount': amount,
        'month': month,
        'year': year,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    final rawCat = json['categoryId'] ?? json['category_id'];
    final catStr = rawCat?.toString();
    return BudgetModel(
      id: json['id']?.toString() ?? '',
      categoryId: (catStr != null && catStr.isNotEmpty) ? catStr : null,
      amount:
          ((json['amount'] ?? json['monthly_limit']) as num?)?.toDouble() ??
              0.0,
      month: (json['month'] as num?)?.toInt() ?? DateTime.now().month,
      year: (json['year'] as num?)?.toInt() ?? DateTime.now().year,
      createdAt: json['createdAt']?.toString() ??
          json['created_at']?.toString() ??
          DateTime.now().toIso8601String(),
      updatedAt: json['updatedAt']?.toString() ??
          json['updated_at']?.toString() ??
          DateTime.now().toIso8601String(),
    );
  }
}

class AppSettings {
  final ThemePreference theme;
  final String currency;
  final String currencySymbol;
  final String dateFormat; // dd/MM/yyyy | MM/dd/yyyy | yyyy-MM-dd
  final String weekStart; // monday | sunday
  final String userName;
  final bool hasCompletedOnboarding;

  const AppSettings({
    this.theme = ThemePreference.light,
    this.currency = 'INR',
    this.currencySymbol = '₹',
    this.dateFormat = 'dd/MM/yyyy',
    this.weekStart = 'monday',
    this.userName = 'Soumyadip',
    this.hasCompletedOnboarding = false,
  });

  AppSettings copyWith({
    ThemePreference? theme,
    String? currency,
    String? currencySymbol,
    String? dateFormat,
    String? weekStart,
    String? userName,
    bool? hasCompletedOnboarding,
  }) {
    return AppSettings(
      theme: theme ?? this.theme,
      currency: currency ?? this.currency,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      dateFormat: dateFormat ?? this.dateFormat,
      weekStart: weekStart ?? this.weekStart,
      userName: userName ?? this.userName,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
    );
  }

  Map<String, dynamic> toJson() => {
        'theme': theme.name,
        'currency': currency,
        'currencySymbol': currencySymbol,
        'dateFormat': dateFormat,
        'weekStart': weekStart,
        'userName': userName,
        'hasCompletedOnboarding': hasCompletedOnboarding,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final tStr = json['theme']?.toString() ?? 'light';
    ThemePreference themePref = ThemePreference.light;
    if (tStr == 'dark') themePref = ThemePreference.dark;
    if (tStr == 'system') themePref = ThemePreference.system;

    return AppSettings(
      theme: themePref,
      currency: json['currency']?.toString() ?? 'INR',
      currencySymbol: json['currencySymbol']?.toString() ?? '₹',
      dateFormat: json['dateFormat']?.toString() ?? 'dd/MM/yyyy',
      weekStart: json['weekStart']?.toString() ?? 'monday',
      userName: json['userName']?.toString() ?? 'Soumyadip',
      hasCompletedOnboarding:
          (json['hasCompletedOnboarding'] ?? false) as bool,
    );
  }
}

class BudgetAlert {
  final String id;
  final String budgetId;
  final int threshold; // 50, 75, 90, 100
  final String categoryName;
  final double spent;
  final double limit;
  final int percent;
  final String date;
  final bool read;

  const BudgetAlert({
    required this.id,
    required this.budgetId,
    required this.threshold,
    required this.categoryName,
    required this.spent,
    required this.limit,
    required this.percent,
    required this.date,
    this.read = false,
  });

  BudgetAlert copyWith({bool? read}) {
    return BudgetAlert(
      id: id,
      budgetId: budgetId,
      threshold: threshold,
      categoryName: categoryName,
      spent: spent,
      limit: limit,
      percent: percent,
      date: date,
      read: read ?? this.read,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'budgetId': budgetId,
        'threshold': threshold,
        'categoryName': categoryName,
        'spent': spent,
        'limit': limit,
        'percent': percent,
        'date': date,
        'read': read,
      };

  factory BudgetAlert.fromJson(Map<String, dynamic> json) {
    return BudgetAlert(
      id: json['id']?.toString() ?? '',
      budgetId: json['budgetId']?.toString() ?? '',
      threshold: (json['threshold'] as num?)?.toInt() ?? 50,
      categoryName: json['categoryName']?.toString() ?? 'Budget',
      spent: (json['spent'] as num?)?.toDouble() ?? 0.0,
      limit: (json['limit'] as num?)?.toDouble() ?? 0.0,
      percent: (json['percent'] as num?)?.toInt() ?? 0,
      date: json['date']?.toString() ?? DateTime.now().toIso8601String(),
      read: (json['read'] ?? false) as bool,
    );
  }
}

enum InsightSeverity { info, success, warning, alert }

class SmartInsight {
  final String id;
  final String type;
  final InsightSeverity severity;
  final String title;
  final String message;
  final String? metric;
  final String? recommendation;
  final String icon;

  const SmartInsight({
    required this.id,
    required this.type,
    required this.severity,
    required this.title,
    required this.message,
    this.metric,
    this.recommendation,
    required this.icon,
  });
}

class FinancialSummary {
  final double totalIncome;
  final double totalExpenses;
  final double periodSavings;
  final double savingsRate;
  final double availableBalance;
  final double incomeChangePercentage;
  final double expenseChangePercentage;
  final double savingsChangePercentage;

  const FinancialSummary({
    required this.totalIncome,
    required this.totalExpenses,
    required this.periodSavings,
    required this.savingsRate,
    required this.availableBalance,
    required this.incomeChangePercentage,
    required this.expenseChangePercentage,
    required this.savingsChangePercentage,
  });

  static const empty = FinancialSummary(
    totalIncome: 0,
    totalExpenses: 0,
    periodSavings: 0,
    savingsRate: 0,
    availableBalance: 0,
    incomeChangePercentage: 0,
    expenseChangePercentage: 0,
    savingsChangePercentage: 0,
  );
}

class CategorySpending {
  final String categoryId;
  final String categoryName;
  final String colorHex;
  final String icon;
  final double amount;
  final double percentage;
  final int transactionCount;

  const CategorySpending({
    required this.categoryId,
    required this.categoryName,
    required this.colorHex,
    required this.icon,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
  });
}

enum BudgetStatus { normal, update, warning, high, exceeded }

class BudgetUtilization {
  final BudgetModel budget;
  final CategoryModel? category;
  final double spent;
  final double limit;
  final double remaining;
  final double percent;
  final BudgetStatus status;

  const BudgetUtilization({
    required this.budget,
    this.category,
    required this.spent,
    required this.limit,
    required this.remaining,
    required this.percent,
    required this.status,
  });
}

class MonthlyChartData {
  final String monthKey;
  final String label;
  final double income;
  final double expenses;
  final double savings;

  const MonthlyChartData({
    required this.monthKey,
    required this.label,
    required this.income,
    required this.expenses,
    required this.savings,
  });
}

class AuthUser {
  final String id;
  final String username;
  final String firstName;
  final String lastName;
  final String welcomeName;
  final String createdAt;
  final bool isOfflineAccount;

  const AuthUser({
    required this.id,
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.welcomeName,
    required this.createdAt,
    this.isOfflineAccount = false,
  });

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final a = firstName.isNotEmpty ? firstName[0] : '';
    final b = lastName.isNotEmpty ? lastName[0] : '';
    final combined = '$a$b'.toUpperCase();
    if (combined.isNotEmpty) return combined;
    return welcomeName.length >= 2
        ? welcomeName.substring(0, 2).toUpperCase()
        : welcomeName.toUpperCase();
  }

  AuthUser copyWith({
    String? welcomeName,
    String? firstName,
    String? lastName,
    bool? isOfflineAccount,
  }) {
    return AuthUser(
      id: id,
      username: username,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      welcomeName: welcomeName ?? this.welcomeName,
      createdAt: createdAt,
      isOfflineAccount: isOfflineAccount ?? this.isOfflineAccount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'firstName': firstName,
        'lastName': lastName,
        'welcomeName': welcomeName,
        'createdAt': createdAt,
        'isOfflineAccount': isOfflineAccount,
      };

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      welcomeName: json['welcomeName']?.toString() ?? 'Friend',
      createdAt:
          json['createdAt']?.toString() ?? DateTime.now().toIso8601String(),
      isOfflineAccount: (json['isOfflineAccount'] ?? false) as bool,
    );
  }
}

class AuthResult {
  final bool success;
  final AuthUser? user;
  final AppSettings? settings;
  final String? error;
  final bool tableMissing;
  final bool networkUnreachable;

  const AuthResult({
    required this.success,
    this.user,
    this.settings,
    this.error,
    this.tableMissing = false,
    this.networkUnreachable = false,
  });
}
