import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../constants/default_data.dart';
import '../models/models.dart';
import '../services/financial_engine.dart';
import '../services/formatters.dart';
import '../state/app_state.dart';
import '../theme/liquid_glass.dart';
import '../widgets/charts_widgets.dart';

class OverviewScreen extends StatelessWidget {
  final VoidCallback onOpenTransactions;
  final VoidCallback onOpenBudgets;
  final VoidCallback onOpenAnalytics;
  final void Function(TransactionModel tx) onEditTransaction;

  const OverviewScreen({
    super.key,
    required this.onOpenTransactions,
    required this.onOpenBudgets,
    required this.onOpenAnalytics,
    required this.onEditTransaction,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summary = state.summary;
    final insights = state.smartInsights;
    final monthly6 = getMonthlyTrendData(state.transactions, monthCount: 6);
    final budgetUtils = state.budgetUtilizations;
    final catMap = {for (final c in state.categories) c.id: c};

    final recentList = List<TransactionModel>.from(state.transactions)
      ..sort((a, b) => b.date.compareTo(a.date));
    final topRecent = recentList.take(6).toList();

    final displayName = state.currentUser?.welcomeName ?? state.settings.userName;
    final initials = state.currentUser?.initials ?? 'PW';
    final sym = state.settings.currencySymbol;
    final code = state.settings.currency;

    return RefreshIndicator(
      color: PennyColors.emerald,
      onRefresh: () => state.forceSyncToSupabase().then((_) {}),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
        14,
        14,
        14,
        MediaQuery.paddingOf(context).bottom + 108,
      ),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        children: [
        // 1. Personalized Greeting Card
        LiquidGlassCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    colors: [PennyColors.emeraldDark, PennyColors.teal, Color(0xFF34D399)],
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Welcome back, $displayName',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: isDark ? Colors.white : PennyColors.lightText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: PennyColors.emerald.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '@${state.currentUser?.username ?? 'personal'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: PennyColors.emerald,
                            ),
                          ),
                        ),
                        const Text(
                          'Real-time overview',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: PennyColors.slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              BouncyTapWrapper(
                onTap: state.replayIntro,
                child: LiquidGlassPill(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  borderRadius: BorderRadius.circular(12),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.refresh_rounded,
                          size: 14, color: PennyColors.emerald),
                      SizedBox(width: 4),
                      Text(
                        'Intro',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. 2x2 Summary KPI Cards
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: MediaQuery.sizeOf(context).width >= 820 ? 4 : 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: MediaQuery.sizeOf(context).width >= 820
              ? 1.45
              : (MediaQuery.sizeOf(context).width < 360 ? 1.15 : 1.26),
          children: [
            _KpiCard(
              title: 'TOTAL INCOME',
              value: summary.totalIncome,
              currencyCode: code,
              symbol: sym,
              icon: Icons.north_east_rounded,
              iconColor: PennyColors.emerald,
              badgeText: _pctText(summary.incomeChangePercentage),
              badgeGood: summary.incomeChangePercentage >= 0,
              footerLabel: 'vs prior',
              onTap: onOpenTransactions,
            ),
            _KpiCard(
              title: 'TOTAL EXPENSES',
              value: summary.totalExpenses,
              currencyCode: code,
              symbol: sym,
              icon: Icons.south_west_rounded,
              iconColor: PennyColors.rose,
              badgeText: _pctText(summary.expenseChangePercentage),
              badgeGood: summary.expenseChangePercentage <= 0,
              footerLabel: 'vs prior',
              onTap: onOpenTransactions,
            ),
            _KpiCard(
              title: 'AVAILABLE BALANCE',
              value: summary.availableBalance,
              currencyCode: code,
              symbol: sym,
              icon: Icons.account_balance_wallet_rounded,
              iconColor: PennyColors.teal,
              badgeText: 'All-Time Net',
              badgeNeutral: true,
              footerLabel: 'Cumulative',
              negativeHighlight: summary.availableBalance < 0,
              onTap: onOpenAnalytics,
            ),
            _KpiCard(
              title: 'PERIOD SAVINGS',
              value: summary.periodSavings,
              currencyCode: code,
              symbol: sym,
              icon: Icons.savings_rounded,
              iconColor: PennyColors.cyan,
              badgeText: '${summary.savingsRate.round()}% Rate',
              badgeGood: summary.savingsRate >= 20,
              footerLabel: summary.periodSavings >= 0 ? 'Retained' : 'Deficit',
              negativeHighlight: summary.periodSavings < 0,
              onTap: onOpenAnalytics,
            ),
          ],
        ),
        const SizedBox(height: 18),

        // 3. Smart Spending Insights
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: PennyColors.emerald.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded,
                        size: 16, color: PennyColors.emerald),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Smart Spending Insights',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : PennyColors.lightText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Auto insights',
              style: TextStyle(fontSize: 10.5, color: PennyColors.slateMuted),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 148,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: insights.take(4).length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, idx) {
              final ins = insights[idx];
              final color = _insightColor(ins.severity);
              return SizedBox(
                width: 280,
                child: LiquidGlassCard(
                  padding: const EdgeInsets.all(14),
                  borderColor: color.withValues(alpha: 0.30),
                  onTap: () => _openInsightSheet(context, ins, color),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(iconDataForName(ins.icon),
                                color: color, size: 16),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              ins.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (ins.metric != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                ins.metric!,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: color,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Text(
                        ins.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.35,
                          color: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF475569),
                        ),
                      ),
                      if (ins.recommendation != null)
                        Text(
                          'Tip: ${ins.recommendation}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: PennyColors.emerald,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // 4. Primary Charts
        IncomeExpenseBarCard(
          data: monthly6,
          currencySymbol: sym,
          currencyCode: code,
        ),
        const SizedBox(height: 14),
        CategoryDonutCard(
          breakdown: state.categoryBreakdown,
          totalExpense: summary.totalExpenses,
          currencySymbol: sym,
          currencyCode: code,
        ),
        const SizedBox(height: 14),
        SpendingAreaCard(
          data: monthly6,
          currencySymbol: sym,
          currencyCode: code,
        ),
        const SizedBox(height: 14),

        // 5. Budget Utilization Preview
        LiquidGlassCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Budget Utilization',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : PennyColors.lightText,
                          ),
                        ),
                        const Text(
                          'Active monthly spending limits',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: PennyColors.slateMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: onOpenBudgets,
                    child: const Text(
                      'Manage →',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: PennyColors.emerald,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (budgetUtils.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: TextButton(
                      onPressed: onOpenBudgets,
                      child: const Text(
                        '+ Set up monthly spending limits',
                        style: TextStyle(
                          color: PennyColors.emerald,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                )
              else
                ...budgetUtils.take(4).map((item) {
                  final name = item.category?.name ?? 'Overall Monthly Limit';
                  final color = item.percent >= 100
                      ? PennyColors.rose
                      : (item.percent >= 90
                          ? PennyColors.orange
                          : (item.percent >= 75
                              ? PennyColors.amber
                              : PennyColors.emerald));
                  final frac = (item.percent / 100).clamp(0.0, 1.0);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '${formatCurrency(item.spent, currencyCode: code, symbol: sym)} / ${formatCurrency(item.limit, currencyCode: code, symbol: sym)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: frac,
                            minHeight: 7,
                            backgroundColor: isDark
                                ? Colors.white.withValues(alpha: 0.10)
                                : const Color(0xFFE2E8F0),
                            valueColor: AlwaysStoppedAnimation<Color>(color),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 6. Recent Transactions
        LiquidGlassCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recent Transactions',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : PennyColors.lightText,
                          ),
                        ),
                        const Text(
                          'Latest recorded activity',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: PennyColors.slateMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: onOpenTransactions,
                    child: const Text(
                      'View All →',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: PennyColors.emerald,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (topRecent.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'No transactions recorded yet.',
                      style: TextStyle(fontSize: 12, color: PennyColors.slateMuted),
                    ),
                  ),
                )
              else
                ...topRecent.map((tx) {
                  final cat = catMap[tx.categoryId];
                  final col =
                      cat != null ? parseColorHex(cat.colorHex) : PennyColors.slateMuted;
                  final isInc = tx.type == TransactionType.income;
                  return InkWell(
                    onTap: () => onEditTransaction(tx),
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: col,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              iconDataForName(cat?.icon ?? 'MoreHorizontal'),
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${cat?.name ?? 'Other'} • ${formatDateDisplay(tx.date, dateFormat: state.settings.dateFormat)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: PennyColors.slateMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${isInc ? '+' : '-'}${formatCurrency(tx.amount, currencyCode: code, symbol: sym)}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: isInc
                                  ? PennyColors.emerald
                                  : (isDark ? Colors.white : PennyColors.lightText),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Copyright Footer
        const Padding(
          padding: EdgeInsets.only(top: 6, bottom: 10),
          child: Center(
            child: Text(
              '© 2026 PennyWise. All rights reserved. Owned by Soumyadip & Kavya',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: PennyColors.emerald,
              ),
            ),
          ),
        ),
      ],
      ),
    );
  }

  void _openInsightSheet(
    BuildContext context,
    SmartInsight ins,
    Color color,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showPennySmoothSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(14),
        child: LiquidGlassCard(
          enableBlur: true,
          borderRadius: BorderRadius.circular(28),
          padding: const EdgeInsets.all(20),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(iconDataForName(ins.icon), color: color, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        ins.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : PennyColors.lightText,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  ins.message,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155),
                  ),
                ),
                if (ins.recommendation != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: PennyColors.emerald.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: PennyColors.emerald.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Text(
                      'Tip: ${ins.recommendation}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: PennyColors.emerald,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _pctText(double pct) {
    if (pct.isNaN || pct.isInfinite || pct == 0) return '0%';
    final r = pct.round();
    return r > 0 ? '+$r%' : '$r%';
  }

  static Color _insightColor(InsightSeverity s) {
    switch (s) {
      case InsightSeverity.alert:
        return PennyColors.rose;
      case InsightSeverity.warning:
        return PennyColors.amber;
      case InsightSeverity.success:
        return PennyColors.emerald;
      case InsightSeverity.info:
        return PennyColors.blue;
    }
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final double value;
  final String currencyCode;
  final String symbol;
  final IconData icon;
  final Color iconColor;
  final String badgeText;
  final bool badgeGood;
  final bool badgeNeutral;
  final String footerLabel;
  final bool negativeHighlight;
  final VoidCallback? onTap;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.currencyCode,
    required this.symbol,
    required this.icon,
    required this.iconColor,
    required this.badgeText,
    this.badgeGood = true,
    this.badgeNeutral = false,
    required this.footerLabel,
    this.negativeHighlight = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeCol = badgeNeutral
        ? PennyColors.slateMuted
        : (badgeGood ? PennyColors.emerald : PennyColors.rose);

    return LiquidGlassCard(
      padding: const EdgeInsets.all(13),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: PennyColors.slateMuted,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: iconColor, size: 15),
              ),
            ],
          ),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: value),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            builder: (context, animVal, _) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatCurrency(animVal, currencyCode: currencyCode, symbol: symbol),
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: negativeHighlight
                      ? PennyColors.rose
                      : (isDark ? Colors.white : PennyColors.lightText),
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeCol.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: badgeCol,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  footerLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: PennyColors.slateMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
