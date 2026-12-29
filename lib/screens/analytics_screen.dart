import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../services/financial_engine.dart';
import '../services/formatters.dart';
import '../state/app_state.dart';
import '../theme/liquid_glass.dart';
import '../widgets/charts_widgets.dart';

class AnalyticsScreen extends StatelessWidget {
  final int visitTick;
  const AnalyticsScreen({super.key, this.visitTick = 0});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sym = state.settings.currencySymbol;
    final code = state.settings.currency;

    final trend12 = getMonthlyTrendData(state.transactions, monthCount: 12);
    final avgOutflow = trend12.isEmpty
        ? 0.0
        : trend12.fold<double>(0, (s, m) => s + m.expenses) / trend12.length;
    final avgInflow = trend12.isEmpty
        ? 0.0
        : trend12.fold<double>(0, (s, m) => s + m.income) / trend12.length;
    final annualPotential = math.max(0.0, state.summary.periodSavings * 12);

    final topBars = state.categoryBreakdown.take(8).toList();

    return RefreshIndicator(
      color: PennyColors.emerald,
      onRefresh: () => state.forceSyncToSupabase().then((_) {}),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
        14,
        14,
        14,
        MediaQuery.paddingOf(context).bottom + 18,
      ),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        children: [
        // 3 Top Analytics Metrics
        _AnalyticMetricCard(
          label: 'AVERAGE MONTHLY OUTFLOW (12M)',
          value: avgOutflow,
          currencyCode: code,
          currencySymbol: sym,
          visitTick: visitTick,
          subtitle: 'Based on past 12 months',
          icon: Icons.south_west_rounded,
          color: PennyColors.rose,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _AnalyticMetricCard(
                label: 'AVG INFLOW',
                value: avgInflow,
                currencyCode: code,
                currencySymbol: sym,
                visitTick: visitTick,
                subtitle: 'Monthly average',
                icon: Icons.north_east_rounded,
                color: PennyColors.emerald,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AnalyticMetricCard(
                label: 'ANNUALIZED SAVINGS',
                value: annualPotential,
                currencyCode: code,
                currencySymbol: sym,
                visitTick: visitTick,
                subtitle: '12x projection',
                icon: Icons.savings_rounded,
                color: PennyColors.teal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 1. 12M Income vs Expenses Bar Chart
        IncomeExpenseBarCard(
          data: trend12,
          currencySymbol: sym,
          currencyCode: code,
          title: 'Income vs Expenses History',
          subtitle: '12-month side-by-side cashflow',
          animTrigger: visitTick,
        ),
        const SizedBox(height: 14),

        // 2. Spending Velocity & Trends Area Chart
        SpendingAreaCard(
          data: trend12,
          currencySymbol: sym,
          currencyCode: code,
          accentColor: PennyColors.blue,
          title: 'Spending Velocity & Trends',
          subtitle: 'Total expense fluctuation over 12 months',
          animTrigger: visitTick,
        ),
        const SizedBox(height: 14),

        // 3. Category Expense Share Donut Chart
        CategoryDonutCard(
          breakdown: state.categoryBreakdown,
          totalExpense: state.summary.totalExpenses,
          currencySymbol: sym,
          currencyCode: code,
          title: 'Category Expense Share',
          subtitle: 'Proportional breakdown of active period',
          animTrigger: visitTick,
        ),
        const SizedBox(height: 14),

        // 4. Monthly Net Savings Chart (Interactive & Expandable in-place)
        NetSavingsBarCard(
          data: trend12,
          currencyCode: code,
          symbol: sym,
          animTrigger: visitTick,
        ),
        const SizedBox(height: 14),

        // 5. Ranked Top Spending Categories Horizontal Bars
        LiquidGlassCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Top Spending Categories',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : PennyColors.lightText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Ranked by outflow',
                    style: TextStyle(fontSize: 10.5, color: PennyColors.slateMuted),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (topBars.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'No expenses recorded for this period.',
                      style: TextStyle(fontSize: 12, color: PennyColors.slateMuted),
                    ),
                  ),
                )
              else
                ...topBars.map((c) {
                  final col = parseColorHex(c.colorHex);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                c.categoryName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '${formatCurrency(c.amount, currencyCode: code, symbol: sym)} (${c.percentage.round()}%)',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey('an_bar_${visitTick}_${c.categoryId}'),
                            tween: Tween<double>(
                              begin: 0.0,
                              end: (c.percentage / 100).clamp(0.0, 1.0),
                            ),
                            duration: const Duration(milliseconds: 900),
                            curve: kPennySpringCurve,
                            builder: (context, animPct, _) => LinearProgressIndicator(
                              value: animPct,
                              minHeight: 7,
                              backgroundColor: isDark
                                  ? Colors.white.withValues(alpha: 0.10)
                                  : const Color(0xFFE2E8F0),
                              valueColor: AlwaysStoppedAnimation<Color>(col),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
      ),
    );
  }
}

class _AnalyticMetricCard extends StatelessWidget {
  final String label;
  final double value;
  final String currencyCode;
  final String currencySymbol;
  final int visitTick;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _AnalyticMetricCard({
    required this.label,
    required this.value,
    required this.currencyCode,
    required this.currencySymbol,
    required this.visitTick,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LiquidGlassCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: PennyColors.slateMuted,
                  ),
                ),
              ),
              Icon(icon, color: color, size: 17),
            ],
          ),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            key: ValueKey('an_metric_${visitTick}_$label'),
            tween: Tween<double>(begin: 0, end: value),
            duration: const Duration(milliseconds: 780),
            curve: kPennySpringCurve,
            builder: (context, animVal, _) => FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatCurrency(
                  animVal,
                  currencyCode: currencyCode,
                  symbol: currencySymbol,
                ),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : PennyColors.lightText,
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 10.5, color: PennyColors.slateMuted),
          ),
        ],
      ),
    );
  }
}
