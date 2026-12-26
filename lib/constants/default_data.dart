import 'package:material_ui/material_ui.dart';
import '../models/models.dart';

const List<CategoryModel> defaultExpenseCategories = [
  CategoryModel(id: 'cat-food', name: 'Food & Dining', type: TransactionType.expense, icon: 'Utensils', colorHex: '#f97316', isDefault: true),
  CategoryModel(id: 'cat-trans', name: 'Transportation', type: TransactionType.expense, icon: 'Car', colorHex: '#3b82f6', isDefault: true),
  CategoryModel(id: 'cat-shop', name: 'Shopping', type: TransactionType.expense, icon: 'ShoppingBag', colorHex: '#ec4899', isDefault: true),
  CategoryModel(id: 'cat-ent', name: 'Entertainment', type: TransactionType.expense, icon: 'Film', colorHex: '#8b5cf6', isDefault: true),
  CategoryModel(id: 'cat-health', name: 'Healthcare', type: TransactionType.expense, icon: 'HeartPulse', colorHex: '#ef4444', isDefault: true),
  CategoryModel(id: 'cat-edu', name: 'Education', type: TransactionType.expense, icon: 'GraduationCap', colorHex: '#14b8a6', isDefault: true),
  CategoryModel(id: 'cat-housing', name: 'Rent & Housing', type: TransactionType.expense, icon: 'Home', colorHex: '#6366f1', isDefault: true),
  CategoryModel(id: 'cat-bills', name: 'Bills & Utilities', type: TransactionType.expense, icon: 'Zap', colorHex: '#eab308', isDefault: true),
  CategoryModel(id: 'cat-travel', name: 'Travel', type: TransactionType.expense, icon: 'Plane', colorHex: '#06b6d4', isDefault: true),
  CategoryModel(id: 'cat-subs', name: 'Subscriptions', type: TransactionType.expense, icon: 'Repeat', colorHex: '#a855f7', isDefault: true),
  CategoryModel(id: 'cat-care', name: 'Personal Care', type: TransactionType.expense, icon: 'Sparkles', colorHex: '#f43f5e', isDefault: true),
  CategoryModel(id: 'cat-misc', name: 'Miscellaneous', type: TransactionType.expense, icon: 'MoreHorizontal', colorHex: '#64748b', isDefault: true),
];

const List<CategoryModel> defaultIncomeCategories = [
  CategoryModel(id: 'cat-salary', name: 'Salary', type: TransactionType.income, icon: 'Briefcase', colorHex: '#10b981', isDefault: true),
  CategoryModel(id: 'cat-free', name: 'Freelancing', type: TransactionType.income, icon: 'Laptop', colorHex: '#059669', isDefault: true),
  CategoryModel(id: 'cat-biz', name: 'Business', type: TransactionType.income, icon: 'Building2', colorHex: '#047857', isDefault: true),
  CategoryModel(id: 'cat-inv', name: 'Investments', type: TransactionType.income, icon: 'TrendingUp', colorHex: '#16a34a', isDefault: true),
  CategoryModel(id: 'cat-int', name: 'Interest', type: TransactionType.income, icon: 'Coins', colorHex: '#84cc16', isDefault: true),
  CategoryModel(id: 'cat-gifts', name: 'Gifts', type: TransactionType.income, icon: 'Gift', colorHex: '#10b981', isDefault: true),
  CategoryModel(id: 'cat-other-inc', name: 'Other Income', type: TransactionType.income, icon: 'PlusCircle', colorHex: '#22c55e', isDefault: true),
];

List<CategoryModel> get allDefaultCategories => [
      ...defaultExpenseCategories,
      ...defaultIncomeCategories,
    ];

class CurrencyOption {
  final String code;
  final String symbol;
  final String name;
  const CurrencyOption(this.code, this.symbol, this.name);
}

const List<CurrencyOption> supportedCurrencies = [
  CurrencyOption('INR', '₹', 'Indian Rupee'),
  CurrencyOption('USD', '\$', 'US Dollar'),
  CurrencyOption('EUR', '€', 'Euro'),
  CurrencyOption('GBP', '£', 'British Pound'),
  CurrencyOption('JPY', '¥', 'Japanese Yen'),
  CurrencyOption('CAD', 'CA\$', 'Canadian Dollar'),
  CurrencyOption('AUD', 'A\$', 'Australian Dollar'),
  CurrencyOption('SGD', 'S\$', 'Singapore Dollar'),
  CurrencyOption('AED', 'AED', 'UAE Dirham'),
];

const List<String> availableCategoryIcons = [
  'Utensils', 'Coffee', 'Car', 'Fuel', 'ShoppingBag', 'ShoppingCart',
  'Film', 'Gamepad2', 'HeartPulse', 'Pill', 'GraduationCap', 'BookOpen',
  'Home', 'Building', 'Zap', 'Wifi', 'Plane', 'Train',
  'Repeat', 'Sparkles', 'MoreHorizontal', 'Briefcase', 'Laptop', 'Building2',
  'TrendingUp', 'Coins', 'Gift', 'PlusCircle', 'Music', 'Shirt',
  'ShieldCheck', 'Smartphone', 'Tv', 'Camera', 'Dumbbell', 'Tag'
];

const List<String> availableCategoryColors = [
  '#f97316', '#ef4444', '#ec4899', '#f43f5e', '#8b5cf6',
  '#6366f1', '#3b82f6', '#06b6d4', '#14b8a6', '#10b981',
  '#059669', '#84cc16', '#eab308', '#64748b', '#475569'
];

IconData iconDataForName(String name) {
  switch (name) {
    case 'Utensils':
      return Icons.restaurant_rounded;
    case 'Coffee':
      return Icons.local_cafe_rounded;
    case 'Car':
      return Icons.directions_car_rounded;
    case 'Fuel':
      return Icons.local_gas_station_rounded;
    case 'ShoppingBag':
      return Icons.shopping_bag_rounded;
    case 'ShoppingCart':
      return Icons.shopping_cart_rounded;
    case 'Film':
      return Icons.movie_rounded;
    case 'Gamepad2':
      return Icons.sports_esports_rounded;
    case 'HeartPulse':
      return Icons.favorite_rounded;
    case 'Pill':
      return Icons.medication_rounded;
    case 'GraduationCap':
      return Icons.school_rounded;
    case 'BookOpen':
      return Icons.menu_book_rounded;
    case 'Home':
      return Icons.home_rounded;
    case 'Building':
      return Icons.account_balance_rounded;
    case 'Zap':
      return Icons.bolt_rounded;
    case 'Wifi':
      return Icons.wifi_rounded;
    case 'Plane':
      return Icons.flight_rounded;
    case 'Train':
      return Icons.train_rounded;
    case 'Repeat':
      return Icons.repeat_rounded;
    case 'Sparkles':
      return Icons.auto_awesome_rounded;
    case 'MoreHorizontal':
      return Icons.more_horiz_rounded;
    case 'Briefcase':
      return Icons.work_rounded;
    case 'Laptop':
      return Icons.laptop_mac_rounded;
    case 'Building2':
      return Icons.business_rounded;
    case 'TrendingUp':
      return Icons.trending_up_rounded;
    case 'TrendingDown':
      return Icons.trending_down_rounded;
    case 'Coins':
      return Icons.monetization_on_rounded;
    case 'Gift':
      return Icons.card_giftcard_rounded;
    case 'PlusCircle':
      return Icons.add_circle_outline_rounded;
    case 'Music':
      return Icons.music_note_rounded;
    case 'Shirt':
      return Icons.checkroom_rounded;
    case 'ShieldCheck':
      return Icons.verified_user_rounded;
    case 'Smartphone':
      return Icons.smartphone_rounded;
    case 'Tv':
      return Icons.tv_rounded;
    case 'Camera':
      return Icons.camera_alt_rounded;
    case 'Dumbbell':
      return Icons.fitness_center_rounded;
    case 'PiggyBank':
      return Icons.savings_rounded;
    case 'AlertTriangle':
      return Icons.warning_amber_rounded;
    case 'AlertOctagon':
      return Icons.error_outline_rounded;
    case 'PieChart':
      return Icons.pie_chart_rounded;
    case 'ArrowUpRight':
      return Icons.arrow_outward_rounded;
    case 'Clock':
      return Icons.schedule_rounded;
    case 'Calendar':
      return Icons.calendar_today_rounded;
    case 'Tag':
    default:
      return Icons.local_offer_rounded;
  }
}

class DemoDataset {
  final List<TransactionModel> transactions;
  final List<BudgetModel> budgets;
  const DemoDataset(this.transactions, this.budgets);
}

DemoDataset generateDemoData() {
  final now = DateTime.now();
  final y = now.year;
  final m = now.month; // 1-12

  String fmtDate(int year, int month, int day) {
    final dt = DateTime(year, month, day);
    return '${dt.year.toString().padLeft(4, '0')}-'
        '${dt.month.toString().padLeft(2, '0')}-'
        '${dt.day.toString().padLeft(2, '0')}';
  }

  final isoNow = now.toIso8601String();

  final transactions = <TransactionModel>[
    // Current month
    TransactionModel(
      id: 'demo-tx-1',
      title: 'Monthly Product Engineering Salary',
      amount: 145000,
      type: TransactionType.income,
      categoryId: 'cat-salary',
      date: fmtDate(y, m, 1),
      paymentMethod: PaymentMethod.bankTransfer,
      notes: 'Direct deposit from TechCorp Labs',
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-2',
      title: 'Apartment Rent & Society Maintenance',
      amount: 32000,
      type: TransactionType.expense,
      categoryId: 'cat-housing',
      date: fmtDate(y, m, 2),
      paymentMethod: PaymentMethod.bankTransfer,
      notes: 'Monthly rent for flat 402',
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-3',
      title: 'Freelance UI/UX Consultation',
      amount: 38000,
      type: TransactionType.income,
      categoryId: 'cat-free',
      date: fmtDate(y, m, 5),
      paymentMethod: PaymentMethod.upi,
      notes: 'Fintech dashboard design milestone 1',
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-4',
      title: 'Whole Foods Organic Groceries',
      amount: 4850,
      type: TransactionType.expense,
      categoryId: 'cat-food',
      date: fmtDate(y, m, 4),
      paymentMethod: PaymentMethod.creditCard,
      notes: 'Weekly pantry essentials and produce',
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-5',
      title: 'Electricity & High-speed Fiber Bill',
      amount: 3450,
      type: TransactionType.expense,
      categoryId: 'cat-bills',
      date: fmtDate(y, m, 6),
      paymentMethod: PaymentMethod.upi,
      notes: 'Tata Power & Airtel broadband',
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-6',
      title: 'Dinner with Team at Smoke House Deli',
      amount: 3800,
      type: TransactionType.expense,
      categoryId: 'cat-food',
      date: fmtDate(y, m, 8),
      paymentMethod: PaymentMethod.creditCard,
      notes: 'Celebration dinner for sprint release',
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-7',
      title: 'Fuel & Metro Transit Card Recharge',
      amount: 2200,
      type: TransactionType.expense,
      categoryId: 'cat-trans',
      date: fmtDate(y, m, 9),
      paymentMethod: PaymentMethod.debitCard,
      notes: 'Shell station petrol and metro pass',
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-8',
      title: 'Quarterly Stock Dividend',
      amount: 8200,
      type: TransactionType.income,
      categoryId: 'cat-inv',
      date: fmtDate(y, m, 10),
      paymentMethod: PaymentMethod.bankTransfer,
      notes: 'Index ETF quarterly payout',
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-9',
      title: 'Noise-Cancelling Headphones',
      amount: 14999,
      type: TransactionType.expense,
      categoryId: 'cat-shop',
      date: fmtDate(y, m, 12),
      paymentMethod: PaymentMethod.creditCard,
      notes: 'Sony WH-1000XM5 on sale',
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-10',
      title: 'Netflix 4K & Spotify Family Plan',
      amount: 999,
      type: TransactionType.expense,
      categoryId: 'cat-subs',
      date: fmtDate(y, m, 14),
      paymentMethod: PaymentMethod.creditCard,
      notes: 'Monthly auto-debit subscription',
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-11',
      title: 'Weekend Getaway Resort Booking',
      amount: 9500,
      type: TransactionType.expense,
      categoryId: 'cat-travel',
      date: fmtDate(y, m, 17),
      paymentMethod: PaymentMethod.creditCard,
      notes: 'Hill station cabin booking',
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-12',
      title: 'Artisanal Coffee & Roasters',
      amount: 1450,
      type: TransactionType.expense,
      categoryId: 'cat-food',
      date: fmtDate(y, m, 19),
      paymentMethod: PaymentMethod.upi,
      notes: 'Blue Tokai espresso beans and pour-over',
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-13',
      title: 'Annual Health Checkup & Dental Cleaning',
      amount: 4200,
      type: TransactionType.expense,
      categoryId: 'cat-health',
      date: fmtDate(y, m, 22),
      paymentMethod: PaymentMethod.debitCard,
      notes: 'Routine medical preventive checkup',
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),

    // Last month
    TransactionModel(
      id: 'demo-tx-prev-1',
      title: 'Monthly Product Engineering Salary',
      amount: 145000,
      type: TransactionType.income,
      categoryId: 'cat-salary',
      date: fmtDate(y, m - 1, 1),
      paymentMethod: PaymentMethod.bankTransfer,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-prev-2',
      title: 'Apartment Rent & Society Maintenance',
      amount: 32000,
      type: TransactionType.expense,
      categoryId: 'cat-housing',
      date: fmtDate(y, m - 1, 2),
      paymentMethod: PaymentMethod.bankTransfer,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-prev-3',
      title: 'Supermarket Groceries & Provisions',
      amount: 12400,
      type: TransactionType.expense,
      categoryId: 'cat-food',
      date: fmtDate(y, m - 1, 7),
      paymentMethod: PaymentMethod.creditCard,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-prev-4',
      title: 'Freelance Mobile App Design',
      amount: 25000,
      type: TransactionType.income,
      categoryId: 'cat-free',
      date: fmtDate(y, m - 1, 12),
      paymentMethod: PaymentMethod.upi,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-prev-5',
      title: 'Utility Bills & Mobile Plan',
      amount: 3100,
      type: TransactionType.expense,
      categoryId: 'cat-bills',
      date: fmtDate(y, m - 1, 14),
      paymentMethod: PaymentMethod.upi,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-prev-6',
      title: 'Netflix 4K & Spotify Family Plan',
      amount: 999,
      type: TransactionType.expense,
      categoryId: 'cat-subs',
      date: fmtDate(y, m - 1, 14),
      paymentMethod: PaymentMethod.creditCard,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-prev-7',
      title: 'Movie Night & IMAX Tickets',
      amount: 1800,
      type: TransactionType.expense,
      categoryId: 'cat-ent',
      date: fmtDate(y, m - 1, 18),
      paymentMethod: PaymentMethod.upi,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-prev-8',
      title: 'Uber & Cab Commutes',
      amount: 2400,
      type: TransactionType.expense,
      categoryId: 'cat-trans',
      date: fmtDate(y, m - 1, 23),
      paymentMethod: PaymentMethod.upi,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-prev-9',
      title: 'Wardrobe & Autumn Jackets',
      amount: 8500,
      type: TransactionType.expense,
      categoryId: 'cat-shop',
      date: fmtDate(y, m - 1, 26),
      paymentMethod: PaymentMethod.creditCard,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),

    // 2 months ago
    TransactionModel(
      id: 'demo-tx-prev2-1',
      title: 'Monthly Product Engineering Salary',
      amount: 145000,
      type: TransactionType.income,
      categoryId: 'cat-salary',
      date: fmtDate(y, m - 2, 1),
      paymentMethod: PaymentMethod.bankTransfer,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-prev2-2',
      title: 'Apartment Rent & Society Maintenance',
      amount: 32000,
      type: TransactionType.expense,
      categoryId: 'cat-housing',
      date: fmtDate(y, m - 2, 2),
      paymentMethod: PaymentMethod.bankTransfer,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-prev2-3',
      title: 'Netflix 4K & Spotify Family Plan',
      amount: 999,
      type: TransactionType.expense,
      categoryId: 'cat-subs',
      date: fmtDate(y, m - 2, 14),
      paymentMethod: PaymentMethod.creditCard,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-prev2-4',
      title: 'Dining Out & Cafes',
      amount: 9800,
      type: TransactionType.expense,
      categoryId: 'cat-food',
      date: fmtDate(y, m - 2, 16),
      paymentMethod: PaymentMethod.creditCard,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
    TransactionModel(
      id: 'demo-tx-prev2-5',
      title: 'Tech Gadgets & USB-C Hub',
      amount: 4500,
      type: TransactionType.expense,
      categoryId: 'cat-shop',
      date: fmtDate(y, m - 2, 22),
      paymentMethod: PaymentMethod.creditCard,
      isDemo: true,
      createdAt: isoNow,
      updatedAt: isoNow,
    ),
  ];

  final budgets = <BudgetModel>[
    BudgetModel(id: 'demo-budget-overall', amount: 85000, month: m, year: y, createdAt: isoNow, updatedAt: isoNow),
    BudgetModel(id: 'demo-budget-food', categoryId: 'cat-food', amount: 15000, month: m, year: y, createdAt: isoNow, updatedAt: isoNow),
    BudgetModel(id: 'demo-budget-shop', categoryId: 'cat-shop', amount: 16000, month: m, year: y, createdAt: isoNow, updatedAt: isoNow),
    BudgetModel(id: 'demo-budget-housing', categoryId: 'cat-housing', amount: 35000, month: m, year: y, createdAt: isoNow, updatedAt: isoNow),
    BudgetModel(id: 'demo-budget-bills', categoryId: 'cat-bills', amount: 6000, month: m, year: y, createdAt: isoNow, updatedAt: isoNow),
    BudgetModel(id: 'demo-budget-trans', categoryId: 'cat-trans', amount: 5000, month: m, year: y, createdAt: isoNow, updatedAt: isoNow),
  ];

  return DemoDataset(transactions, budgets);
}
