import 'package:intl/intl.dart';
import '../models/models.dart';
import 'formatters.dart';

class DateInterval {
  final DateTime start;
  final DateTime end;
  const DateInterval(this.start, this.end);
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _endOfMonth(DateTime d) => DateTime(d.year, d.month + 1, 0);

DateInterval getDateIntervalForPeriod(
  TimePeriod period, {
  DateTime? customStart,
  DateTime? customEnd,
  DateTime? refDate,
}) {
  final ref = refDate ?? DateTime.now();
  switch (period) {
    case TimePeriod.p7d:
      return DateInterval(_dateOnly(ref.subtract(const Duration(days: 6))), _dateOnly(ref));
    case TimePeriod.thisMonth:
      return DateInterval(DateTime(ref.year, ref.month, 1), _endOfMonth(ref));
    case TimePeriod.lastMonth:
      final prev = DateTime(ref.year, ref.month - 1, 1);
      return DateInterval(prev, _endOfMonth(prev));
    case TimePeriod.p3m:
      return DateInterval(_dateOnly(ref.subtract(const Duration(days: 89))), _dateOnly(ref));
    case TimePeriod.thisYear:
      return DateInterval(DateTime(ref.year, 1, 1), DateTime(ref.year, 12, 31));
    case TimePeriod.custom:
      if (customStart != null && customEnd != null) {
        return DateInterval(_dateOnly(customStart), _dateOnly(customEnd));
      }
      return DateInterval(DateTime(ref.year, ref.month, 1), _endOfMonth(ref));
    case TimePeriod.all:
      return DateInterval(DateTime(2000, 1, 1), DateTime(2099, 12, 31));
  }
}

DateInterval getPreviousIntervalForPeriod(TimePeriod period, {DateTime? refDate}) {
  final ref = refDate ?? DateTime.now();
  switch (period) {
    case TimePeriod.p7d:
      return DateInterval(
        _dateOnly(ref.subtract(const Duration(days: 13))),
        _dateOnly(ref.subtract(const Duration(days: 7))),
      );
    case TimePeriod.thisMonth:
      final prev = DateTime(ref.year, ref.month - 1, 1);
      return DateInterval(prev, _endOfMonth(prev));
    case TimePeriod.lastMonth:
      final prev2 = DateTime(ref.year, ref.month - 2, 1);
      return DateInterval(prev2, _endOfMonth(prev2));
    case TimePeriod.p3m:
      return DateInterval(
        _dateOnly(ref.subtract(const Duration(days: 179))),
        _dateOnly(ref.subtract(const Duration(days: 90))),
      );
    case TimePeriod.thisYear:
      return DateInterval(DateTime(ref.year - 1, 1, 1), DateTime(ref.year - 1, 12, 31));
    case TimePeriod.custom:
    case TimePeriod.all:
      return DateInterval(DateTime(ref.year, ref.month - 1, ref.day), _dateOnly(ref));
  }
}

List<TransactionModel> filterTransactionsByInterval(
  List<TransactionModel> transactions,
  DateInterval interval,
) {
  final sMs = _dateOnly(interval.start).millisecondsSinceEpoch;
  final eMs = _dateOnly(interval.end).millisecondsSinceEpoch;
  return transactions.where((t) {
    try {
      final dt = _dateOnly(DateTime.parse(t.date));
      final ms = dt.millisecondsSinceEpoch;
      return ms >= sMs && ms <= eMs;
    } catch (_) {
      return false;
    }
  }).toList();
}

FinancialSummary calculateSummaryMetrics(
  List<TransactionModel> allTransactions,
  TimePeriod period, {
  DateTime? customStart,
  DateTime? customEnd,
  DateTime? refDate,
}) {
  final interval = getDateIntervalForPeriod(
    period,
    customStart: customStart,
    customEnd: customEnd,
    refDate: refDate,
  );
  final currentTx = period == TimePeriod.all
      ? allTransactions
      : filterTransactionsByInterval(allTransactions, interval);

  final prevInterval = getPreviousIntervalForPeriod(period, refDate: refDate);
  final prevTx = filterTransactionsByInterval(allTransactions, prevInterval);

  final totalIncome = currentTx
      .where((t) => t.type == TransactionType.income)
      .fold<double>(0, (s, t) => s + t.amount);
  final totalExpenses = currentTx
      .where((t) => t.type == TransactionType.expense)
      .fold<double>(0, (s, t) => s + t.amount);

  final periodSavings = totalIncome - totalExpenses;
  final savingsRate = totalIncome > 0 ? (periodSavings / totalIncome) * 100 : 0.0;

  final prevIncome = prevTx
      .where((t) => t.type == TransactionType.income)
      .fold<double>(0, (s, t) => s + t.amount);
  final prevExpenses = prevTx
      .where((t) => t.type == TransactionType.expense)
      .fold<double>(0, (s, t) => s + t.amount);
  final prevSavings = prevIncome - prevExpenses;

  final allIncome = allTransactions
      .where((t) => t.type == TransactionType.income)
      .fold<double>(0, (s, t) => s + t.amount);
  final allExpenses = allTransactions
      .where((t) => t.type == TransactionType.expense)
      .fold<double>(0, (s, t) => s + t.amount);
  final availableBalance = allIncome - allExpenses;

  double calcChange(double curr, double prev) {
    if (prev == 0) return curr > 0 ? 100.0 : 0.0;
    return ((curr - prev) / prev) * 100;
  }

  return FinancialSummary(
    totalIncome: totalIncome,
    totalExpenses: totalExpenses,
    periodSavings: periodSavings,
    savingsRate: savingsRate,
    availableBalance: availableBalance,
    incomeChangePercentage: calcChange(totalIncome, prevIncome),
    expenseChangePercentage: calcChange(totalExpenses, prevExpenses),
    savingsChangePercentage: calcChange(periodSavings, prevSavings),
  );
}

List<CategorySpending> getCategoryExpenseBreakdown(
  List<TransactionModel> transactions,
  List<CategoryModel> categories,
) {
  final catMap = {for (final c in categories) c.id: c};
  final expenses = transactions.where((t) => t.type == TransactionType.expense).toList();
  final totalExpense = expenses.fold<double>(0, (s, t) => s + t.amount);

  final grouped = <String, ({double amount, int count})>{};
  for (final t in expenses) {
    final prev = grouped[t.categoryId] ?? (amount: 0.0, count: 0);
    grouped[t.categoryId] = (amount: prev.amount + t.amount, count: prev.count + 1);
  }

  final result = grouped.entries.map((entry) {
    final cat = catMap[entry.key] ??
        CategoryModel(
          id: entry.key,
          name: 'Other',
          type: TransactionType.expense,
          icon: 'MoreHorizontal',
          colorHex: '#94a3b8',
        );
    return CategorySpending(
      categoryId: entry.key,
      categoryName: cat.name,
      colorHex: cat.colorHex,
      icon: cat.icon,
      amount: entry.value.amount,
      percentage: totalExpense > 0 ? (entry.value.amount / totalExpense) * 100 : 0.0,
      transactionCount: entry.value.count,
    );
  }).toList();

  result.sort((a, b) => b.amount.compareTo(a.amount));
  return result;
}

List<MonthlyChartData> getMonthlyTrendData(
  List<TransactionModel> transactions, {
  int monthCount = 6,
  DateTime? refDate,
}) {
  final ref = refDate ?? DateTime.now();
  final result = <MonthlyChartData>[];

  for (var i = monthCount - 1; i >= 0; i--) {
    final d = DateTime(ref.year, ref.month - i, 1);
    final start = DateTime(d.year, d.month, 1);
    final end = _endOfMonth(d);
    final monthTx = filterTransactionsByInterval(transactions, DateInterval(start, end));

    final income = monthTx
        .where((t) => t.type == TransactionType.income)
        .fold<double>(0, (s, t) => s + t.amount);
    final expenses = monthTx
        .where((t) => t.type == TransactionType.expense)
        .fold<double>(0, (s, t) => s + t.amount);

    result.add(MonthlyChartData(
      monthKey: DateFormat('yyyy-MM').format(d),
      label: DateFormat('MMM yy').format(d),
      income: income,
      expenses: expenses,
      savings: income - expenses,
    ));
  }
  return result;
}

List<BudgetUtilization> calculateBudgetUtilization(
  List<BudgetModel> budgets,
  List<TransactionModel> transactions,
  List<CategoryModel> categories, {
  int? targetMonth,
  int? targetYear,
}) {
  final now = DateTime.now();
  final m = targetMonth ?? now.month;
  final y = targetYear ?? now.year;

  final catMap = {for (final c in categories) c.id: c};
  final monthStart = DateTime(y, m, 1);
  final monthEnd = _endOfMonth(monthStart);

  final monthExpenses = filterTransactionsByInterval(
    transactions,
    DateInterval(monthStart, monthEnd),
  ).where((t) => t.type == TransactionType.expense).toList();

  final overallSpent = monthExpenses.fold<double>(0, (s, t) => s + t.amount);
  final catSpent = <String, double>{};
  for (final t in monthExpenses) {
    catSpent[t.categoryId] = (catSpent[t.categoryId] ?? 0) + t.amount;
  }

  final currentBudgets = budgets.where((b) => b.month == m && b.year == y).toList();

  return currentBudgets.map((b) {
    final isOverall = b.categoryId == null || b.categoryId!.isEmpty;
    final spent = isOverall ? overallSpent : (catSpent[b.categoryId!] ?? 0.0);
    final limit = b.amount;
    final percent = limit > 0 ? (spent / limit) * 100 : 0.0;
    final remaining = limit - spent;

    var status = BudgetStatus.normal;
    if (percent >= 100) {
      status = BudgetStatus.exceeded;
    } else if (percent >= 90) {
      status = BudgetStatus.high;
    } else if (percent >= 75) {
      status = BudgetStatus.warning;
    } else if (percent >= 50) {
      status = BudgetStatus.update;
    }

    return BudgetUtilization(
      budget: b,
      category: !isOverall ? catMap[b.categoryId!] : null,
      spent: spent,
      limit: limit,
      remaining: remaining,
      percent: percent,
      status: status,
    );
  }).toList();
}

List<SmartInsight> generateSmartInsights(
  List<TransactionModel> transactions,
  List<BudgetModel> budgets,
  List<CategoryModel> categories, {
  String currencyCode = 'INR',
  String currencySymbol = '₹',
  DateTime? refDate,
}) {
  if (transactions.isEmpty) {
    return const [
      SmartInsight(
        id: 'insight-welcome',
        type: 'recommendation',
        severity: InsightSeverity.info,
        title: 'Welcome to PennyWise!',
        message:
            'Add your first income or expense transaction to unlock personalized spending insights and automated financial analytics.',
        recommendation: 'Tap + below to record your first entry.',
        icon: 'Sparkles',
      ),
    ];
  }

  final ref = refDate ?? DateTime.now();
  final catMap = {for (final c in categories) c.id: c};
  final insights = <SmartInsight>[];

  final curInterval = DateInterval(DateTime(ref.year, ref.month, 1), _endOfMonth(ref));
  final prevDate = DateTime(ref.year, ref.month - 1, 1);
  final prevInterval = DateInterval(prevDate, _endOfMonth(prevDate));

  final curTx = filterTransactionsByInterval(transactions, curInterval);
  final prevTx = filterTransactionsByInterval(transactions, prevInterval);

  final curExpenses = curTx.where((t) => t.type == TransactionType.expense).toList();
  final prevExpenses = prevTx.where((t) => t.type == TransactionType.expense).toList();
  final curIncome = curTx.where((t) => t.type == TransactionType.income).toList();

  final totalCurExpense = curExpenses.fold<double>(0, (s, t) => s + t.amount);
  final totalPrevExpense = prevExpenses.fold<double>(0, (s, t) => s + t.amount);
  final totalCurIncome = curIncome.fold<double>(0, (s, t) => s + t.amount);

  String fmt(double v) =>
      formatCurrency(v, currencyCode: currencyCode, symbol: currencySymbol);

  // 1. Savings rate insight
  if (totalCurIncome > 0) {
    final netSavings = totalCurIncome - totalCurExpense;
    final rate = ((netSavings / totalCurIncome) * 100).round();
    if (rate >= 30) {
      insights.add(SmartInsight(
        id: 'insight-savings-high',
        type: 'savings',
        severity: InsightSeverity.success,
        title: 'Exceptional Savings Rate',
        message:
            "You're saving $rate% (${fmt(netSavings)}) of your total earnings this month.",
        metric: '$rate% saved',
        recommendation:
            "You're ahead of the 50/30/20 rule! Consider investing part of this surplus.",
        icon: 'TrendingUp',
      ));
    } else if (rate > 0) {
      insights.add(SmartInsight(
        id: 'insight-savings-positive',
        type: 'savings',
        severity: InsightSeverity.info,
        title: 'Positive Cash Flow',
        message:
            'Your savings rate is $rate%, retaining ${fmt(netSavings)} from this month.',
        metric: '$rate% saved',
        recommendation:
            'Target a 20% savings cushion to accelerate emergency and investment funds.',
        icon: 'PiggyBank',
      ));
    } else {
      insights.add(SmartInsight(
        id: 'insight-savings-deficit',
        type: 'warning',
        severity: InsightSeverity.alert,
        title: 'Deficit Spending Alert',
        message:
            'Expenses exceed income by ${fmt(netSavings.abs())} this month.',
        metric: '$rate% deficit',
        recommendation:
            'Review discretionary non-essential categories to prevent dipping into reserves.',
        icon: 'AlertTriangle',
      ));
    }
  }

  // 2. MoM spending comparison
  if (totalPrevExpense > 0 && totalCurExpense > 0) {
    final diff = totalCurExpense - totalPrevExpense;
    final pct = ((diff.abs() / totalPrevExpense) * 100).round();
    if (diff > 0 && pct >= 10) {
      insights.add(SmartInsight(
        id: 'insight-mom-higher',
        type: 'comparison',
        severity: InsightSeverity.warning,
        title: 'Spending Surge vs Last Month',
        message:
            'Total spending is $pct% higher than last month (${fmt(totalCurExpense)} vs ${fmt(totalPrevExpense)}).',
        metric: '+$pct%',
        recommendation:
            'Check if this reflects a one-off purchase or recurring inflation.',
        icon: 'TrendingDown',
      ));
    } else if (diff < 0 && pct >= 8) {
      insights.add(SmartInsight(
        id: 'insight-mom-lower',
        type: 'comparison',
        severity: InsightSeverity.success,
        title: 'Reduced Monthly Outflow',
        message:
            'Great discipline! Expenses fell by $pct% compared to last month (${fmt(totalCurExpense)} vs ${fmt(totalPrevExpense)}).',
        metric: '-$pct%',
        recommendation: 'Maintain this trajectory to boost your monthly savings.',
        icon: 'ShieldCheck',
      ));
    }
  }

  // 3. Highest spending category
  final catBreakdown = getCategoryExpenseBreakdown(curExpenses, categories);
  if (catBreakdown.isNotEmpty && totalCurExpense > 0) {
    final top = catBreakdown.first;
    final pct = top.percentage.round();
    insights.add(SmartInsight(
      id: 'insight-highest-cat',
      type: 'highest',
      severity: pct > 45 ? InsightSeverity.warning : InsightSeverity.info,
      title: 'Top Outflow Driver',
      message:
          '${top.categoryName} accounts for $pct% of your expenses (${fmt(top.amount)}) across ${top.transactionCount} transaction${top.transactionCount > 1 ? 's' : ''}.',
      metric: '$pct% of total',
      recommendation: pct > 45
          ? 'Heavy concentration in one category. Review potential optimizations.'
          : null,
      icon: 'PieChart',
    ));
  }

  // 4. Category MoM spike
  final prevBreakdown = getCategoryExpenseBreakdown(prevExpenses, categories);
  final prevCatMap = {for (final c in prevBreakdown) c.categoryId: c.amount};
  for (final curr in catBreakdown) {
    final prevAmt = prevCatMap[curr.categoryId];
    if (prevAmt != null && prevAmt >= 2000 && curr.amount >= 2000) {
      final pct = (((curr.amount - prevAmt) / prevAmt) * 100).round();
      if (pct >= 25) {
        insights.add(SmartInsight(
          id: 'insight-cat-surge-${curr.categoryId}',
          type: 'pattern',
          severity: InsightSeverity.warning,
          title: '${curr.categoryName} Spike',
          message:
              'You spent $pct% more on ${curr.categoryName} (${fmt(curr.amount)}) vs last month (${fmt(prevAmt)}).',
          metric: '+$pct%',
          icon: 'ArrowUpRight',
        ));
        break;
      }
    }
  }

  // 5. Budget warning & exceeded
  final currentBudgets = budgets
      .where((b) => b.month == ref.month && b.year == ref.year)
      .toList();
  for (final b in currentBudgets) {
    final isOverall = b.categoryId == null || b.categoryId!.isEmpty;
    final catName =
        isOverall ? 'Overall Monthly' : (catMap[b.categoryId!]?.name ?? 'Category');
    final spent = isOverall
        ? totalCurExpense
        : curExpenses
            .where((t) => t.categoryId == b.categoryId)
            .fold<double>(0, (s, t) => s + t.amount);
    if (b.amount > 0) {
      final pct = ((spent / b.amount) * 100).round();
      if (pct >= 100) {
        insights.add(SmartInsight(
          id: 'insight-budget-exceeded-${b.id}',
          type: 'warning',
          severity: InsightSeverity.alert,
          title: '$catName Budget Exceeded',
          message:
              'You spent ${fmt(spent)} against your ${fmt(b.amount)} limit ($pct% consumed).',
          metric: '$pct%',
          recommendation:
              'Pause non-essential transactions in this category until next month.',
          icon: 'AlertOctagon',
        ));
      } else if (pct >= 80) {
        insights.add(SmartInsight(
          id: 'insight-budget-near-${b.id}',
          type: 'warning',
          severity: InsightSeverity.warning,
          title: 'Approaching $catName Limit',
          message:
              'You used $pct% of your $catName budget. Remaining: ${fmt(b.amount - spent)}.',
          metric: '$pct% used',
          icon: 'Clock',
        ));
      }
    }
  }

  // 6. Recurring commitment detection (24-35 day cycles)
  final expSorted = transactions
      .where((t) => t.type == TransactionType.expense)
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  final checked = <String>{};
  for (var i = 0; i < expSorted.length; i++) {
    final t1 = expSorted[i];
    final key = '${t1.title.trim().toLowerCase()}_${t1.amount}';
    if (checked.contains(key)) continue;

    var matches = 1;
    final parsedFirst = DateTime.tryParse(t1.date);
    if (parsedFirst == null) continue;
    var lastDt = parsedFirst;

    for (var j = i + 1; j < expSorted.length; j++) {
      final t2 = expSorted[j];
      if (t1.title.trim().toLowerCase() == t2.title.trim().toLowerCase() &&
          (t1.amount - t2.amount).abs() <= 50) {
        final curDt = DateTime.tryParse(t2.date);
        if (curDt != null) {
          final days = curDt.difference(lastDt).inDays.abs();
          if (days >= 24 && days <= 35) {
            matches++;
            lastDt = curDt;
          }
        }
      }
    }

    if (matches >= 2) {
      checked.add(key);
      insights.add(SmartInsight(
        id: 'insight-recurring-item',
        type: 'recurring',
        severity: InsightSeverity.info,
        title: 'Recurring Commitment Identified',
        message:
            '"${t1.title}" (${fmt(t1.amount)}) recurred across $matches billing cycles.',
        metric: 'Monthly recurring',
        recommendation:
            'Verify this recurring charge continues to provide active value.',
        icon: 'Repeat',
      ));
      break;
    }
  }

  // 7. Weekend spike
  var weekendSum = 0.0;
  for (final t in curExpenses) {
    final dt = DateTime.tryParse(t.date);
    if (dt != null &&
        (dt.weekday == DateTime.saturday || dt.weekday == DateTime.sunday)) {
      weekendSum += t.amount;
    }
  }
  if (totalCurExpense > 5000 && weekendSum > 0) {
    final weekendPct = ((weekendSum / totalCurExpense) * 100).round();
    if (weekendPct >= 35) {
      insights.add(SmartInsight(
        id: 'insight-weekend-spend',
        type: 'pattern',
        severity: InsightSeverity.info,
        title: 'Weekend Spending Spike',
        message:
            '$weekendPct% of your monthly expenses occurred on weekends (${fmt(weekendSum)}).',
        metric: '$weekendPct% weekends',
        recommendation:
            'Planning weekend leisure and dining in advance can save up to 15% each month.',
        icon: 'Calendar',
      ));
    }
  }

  return insights;
}
