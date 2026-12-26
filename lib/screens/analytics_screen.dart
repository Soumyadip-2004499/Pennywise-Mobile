import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/financial_engine.dart';
import '../services/formatters.dart';
import '../state/app_state.dart';
import '../theme/liquid_glass.dart';
import '../widgets/charts_widgets.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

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

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 108),
      physics: const BouncingScrollPhysics(),
      children: [
        // 3 Top Analytics Metrics
        _AnalyticMetricCard(
          label: 'AVERAGE MONTHLY OUTFLOW (12M)',
          value: formatCurrency(avgOutflow, currencyCode: code, symbol: sym),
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
                value: formatCurrency(avgInflow, currencyCode: code, symbol: sym),
                subtitle: 'Monthly average',
                icon: Icons.north_east_rounded,
                color: PennyColors.emerald,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AnalyticMetricCard(
                label: 'ANNUALIZED SAVINGS',
                value: formatCurrency(annualPotential,
                    currencyCode: code, symbol: sym),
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
        ),
        const SizedBox(height: 14),

        // 4. Monthly Net Savings Chart
        _NetSavingsChartCard(
          data: trend12,
          currencyCode: code,
          symbol: sym,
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
                          child: LinearProgressIndicator(
                            value: (c.percentage / 100).clamp(0.0, 1.0),
                            minHeight: 7,
                            backgroundColor: isDark
                                ? Colors.white.withValues(alpha: 0.10)
                                : const Color(0xFFE2E8F0),
                            valueColor: AlwaysStoppedAnimation<Color>(col),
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
    );
  }
}

class _AnalyticMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _AnalyticMetricCard({
    required this.label,
    required this.value,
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
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : PennyColors.lightText,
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

class _NetSavingsChartCard extends StatelessWidget {
  final List<MonthlyChartData> data;
  final String currencyCode;
  final String symbol;

  const _NetSavingsChartCard({
    required this.data,
    required this.currencyCode,
    required this.symbol,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    var minY = 0.0;
    var maxY = 100.0;
    for (final m in data) {
      minY = math.min(minY, m.savings);
      maxY = math.max(maxY, m.savings);
    }
    maxY = maxY * 1.15;
    if (minY < 0) minY = minY * 1.15;

    return LiquidGlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Monthly Net Savings',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : PennyColors.lightText,
            ),
          ),
          const Text(
            'Savings retention trend across 12 months',
            style: TextStyle(fontSize: 11, color: PennyColors.slateMuted),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 190,
            child: BarChart(
              BarChartData(
                minY: minY,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: Colors.grey.withValues(alpha: 0.14),
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) =>
                        isDark ? const Color(0xFF0F172A) : Colors.white,
                    getTooltipItem: (group, _, rod, _) {
                      final m = data[group.x];
                      return BarTooltipItem(
                        '${m.label}\n${formatCurrency(m.savings, currencyCode: currencyCode, symbol: symbol)}',
                        TextStyle(
                          color: m.savings >= 0 ? PennyColors.teal : PennyColors.rose,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      getTitlesWidget: (val, _) => Text(
                        formatCompactCurrency(val, symbol),
                        style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, _) {
                        final idx = val.toInt();
                        if (idx < 0 || idx >= data.length || idx % 2 != 0) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            data[idx].label,
                            style: const TextStyle(fontSize: 9.5, color: Color(0xFF94A3B8)),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(data.length, (i) {
                  final val = data[i].savings;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: val,
                        width: 10,
                        color: val >= 0 ? PennyColors.teal : PennyColors.roseSoft,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
