import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../services/formatters.dart';
import '../theme/liquid_glass.dart';

/// Opens an interactive expanded chart detail view growing smoothly out of the
/// tapped card's exact screen coordinates (`cardKey`).
void _openChartInPlace({
  required BuildContext context,
  required GlobalKey cardKey,
  required Widget Function(BuildContext ctx) builder,
}) {
  HapticFeedback.lightImpact();
  final box = cardKey.currentContext?.findRenderObject() as RenderBox?;
  final size = MediaQuery.sizeOf(context);
  final origin = box != null && box.hasSize
      ? box.localToGlobal(box.size.center(Offset.zero))
      : Offset(size.width / 2, size.height / 2);

  final alignX = ((origin.dx / size.width) * 2 - 1).clamp(-1.0, 1.0);
  final alignY = ((origin.dy / size.height) * 2 - 1).clamp(-1.0, 1.0);

  Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 460),
      reverseTransitionDuration: const Duration(milliseconds: 360),
      pageBuilder: (ctx, anim, secAnim) => builder(ctx),
      transitionsBuilder: (ctx, anim, secAnim, child) {
        final curved = CurvedAnimation(parent: anim, curve: kPennySpringCurve);
        final dx = math.max(origin.dx, size.width - origin.dx);
        final dy = math.max(origin.dy, size.height - origin.dy);
        final maxR = math.sqrt(dx * dx + dy * dy) * 1.08;

        return ClipPath(
          clipper: CirclePortalClipper(
            center: origin,
            radius: curved.value * maxR,
          ),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
            alignment: Alignment(alignX, alignY),
            child: FadeTransition(
              opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
              child: child,
            ),
          ),
        );
      },
    ),
  );
}

class _ExpandPill extends StatelessWidget {
  final VoidCallback onTap;
  const _ExpandPill({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BouncyTapWrapper(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: PennyColors.emerald.withValues(alpha: isDark ? 0.16 : 0.11),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: PennyColors.emerald.withValues(alpha: 0.30),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.open_in_full_rounded, size: 12, color: PennyColors.emerald),
            SizedBox(width: 4),
            Text(
              'Inspect',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: PennyColors.emerald,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpandedGraphScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget chart;
  final List<Widget> details;

  const _ExpandedGraphScaffold({
    required this.title,
    required this.subtitle,
    required this.chart,
    required this.details,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680, maxHeight: 740),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: (isDark ? const Color(0xFF0C1322) : Colors.white)
                        .withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : Colors.white,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.32),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: isDark
                                          ? Colors.white
                                          : PennyColors.lightText,
                                    ),
                                  ),
                                  Text(
                                    subtitle,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: PennyColors.slateMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            BouncyTapWrapper(
                              onTap: () => Navigator.pop(context),
                              child: LiquidGlassPill(
                                padding: const EdgeInsets.all(8),
                                borderRadius: BorderRadius.circular(12),
                                child: const Icon(Icons.close_rounded, size: 18),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(height: 240, child: chart),
                        const SizedBox(height: 14),
                        Expanded(
                          child: ListView(
                            physics: const BouncingScrollPhysics(),
                            children: details,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class IncomeExpenseBarCard extends StatefulWidget {
  final List<MonthlyChartData> data;
  final String currencySymbol;
  final String currencyCode;
  final String title;
  final String subtitle;
  final int animTrigger;

  const IncomeExpenseBarCard({
    super.key,
    required this.data,
    required this.currencySymbol,
    required this.currencyCode,
    this.title = 'Income vs Expenses',
    this.subtitle = '6-Month cashflow comparison',
    this.animTrigger = 0,
  });

  @override
  State<IncomeExpenseBarCard> createState() => _IncomeExpenseBarCardState();
}

class _IncomeExpenseBarCardState extends State<IncomeExpenseBarCard>
    with SingleTickerProviderStateMixin {
  final _cardKey = GlobalKey();
  int? _touchedIndex;
  late final AnimationController _entryCtrl;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant IncomeExpenseBarCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animTrigger != oldWidget.animTrigger) {
      _touchedIndex = null;
      _entryCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    super.dispose();
  }

  void _openExpanded() {
    _openChartInPlace(
      context: context,
      cardKey: _cardKey,
      builder: (_) => _IncomeExpenseExpandedDialog(
        data: widget.data,
        currencyCode: widget.currencyCode,
        currencySymbol: widget.currencySymbol,
        title: widget.title,
        subtitle: '${widget.subtitle} • Tap any month bar or row',
        initialIndex: _touchedIndex,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    var maxVal = 100.0;
    for (final m in widget.data) {
      maxVal = math.max(maxVal, math.max(m.income, m.expenses));
    }
    maxVal = maxVal * 1.18;

    final selected = (_touchedIndex != null &&
            _touchedIndex! >= 0 &&
            _touchedIndex! < widget.data.length)
        ? widget.data[_touchedIndex!]
        : null;

    return LiquidGlassCard(
      key: _cardKey,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _openExpanded,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : PennyColors.lightText,
                        ),
                      ),
                      Text(
                        widget.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11, color: PennyColors.slateMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _ExpandPill(onTap: _openExpanded),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _LegendDot(color: PennyColors.emerald, label: 'Income'),
                    SizedBox(width: 10),
                    _LegendDot(color: PennyColors.roseSoft, label: 'Expense'),
                  ],
                ),
                if (selected != null)
                  Text(
                    '${selected.label}: +${formatCompactCurrency(selected.income, widget.currencySymbol)} / -${formatCompactCurrency(selected.expenses, widget.currencySymbol)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: PennyColors.emerald,
                    ),
                  )
                else
                  const Text(
                    'Tap bars or Inspect',
                    style: TextStyle(fontSize: 10, color: PennyColors.slateMuted),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 200,
            child: AnimatedBuilder(
              animation: _entryCtrl,
              builder: (context, _) {
                final t = _entryCtrl.value;
                return BarChart(
                  duration: _entryCtrl.isAnimating
                      ? Duration.zero
                      : const Duration(milliseconds: 300),
                  curve: kPennySpringCurve,
                  BarChartData(
                    maxY: maxVal,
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
                      touchCallback: (event, response) {
                        if (event is FlTapUpEvent || event is FlLongPressStart) {
                          HapticFeedback.selectionClick();
                        }
                        final spot = response?.spot;
                        final idx = spot?.touchedBarGroupIndex;
                        if (idx != _touchedIndex) {
                          setState(() => _touchedIndex = idx);
                        }
                      },
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) =>
                            isDark ? const Color(0xFF0F172A) : Colors.white,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          final m = widget.data[group.x];
                          final isInc = rodIndex == 0;
                          final actualVal = isInc ? m.income : m.expenses;
                          return BarTooltipItem(
                            '${m.label}\n${isInc ? 'Income' : 'Expenses'}: ${formatCurrency(actualVal, currencyCode: widget.currencyCode, symbol: widget.currencySymbol)}',
                            TextStyle(
                              color: isInc ? PennyColors.emerald : PennyColors.roseSoft,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles:
                          const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles:
                          const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 44,
                          getTitlesWidget: (val, _) => Text(
                            formatCompactCurrency(val, widget.currencySymbol),
                            style: const TextStyle(
                                fontSize: 10, color: Color(0xFF94A3B8)),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (val, _) {
                            final idx = val.toInt();
                            if (idx < 0 || idx >= widget.data.length) {
                              return const SizedBox.shrink();
                            }
                            if (widget.data.length > 7 && idx % 2 != 0) {
                              return const SizedBox.shrink();
                            }
                            final isSel = idx == _touchedIndex;
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                widget.data[idx].label,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight:
                                      isSel ? FontWeight.w900 : FontWeight.w500,
                                  color: isSel
                                      ? PennyColors.emerald
                                      : const Color(0xFF94A3B8),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(widget.data.length, (i) {
                      final d = widget.data[i];
                      final isSel = _touchedIndex == i;
                      final baseW = widget.data.length > 7 ? 7.0 : 12.0;
                      final barW = isSel ? baseW + 3 : baseW;
                      final stagger = widget.data.length <= 1
                          ? 0.0
                          : (i / (widget.data.length - 1)) * 0.34;
                      final incFrac = kPennySpringCurve.transform(
                        ((t - stagger) / 0.62).clamp(0.0, 1.0),
                      );
                      final expFrac = kPennySpringCurve.transform(
                        ((t - stagger - 0.04) / 0.62).clamp(0.0, 1.0),
                      );
                      return BarChartGroupData(
                        x: i,
                        barsSpace: 4,
                        barRods: [
                          BarChartRodData(
                            toY: d.income * incFrac,
                            width: barW,
                            color: PennyColors.emerald.withValues(
                                alpha: _touchedIndex == null || isSel ? 1.0 : 0.45),
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4)),
                          ),
                          BarChartRodData(
                            toY: d.expenses * expFrac,
                            width: barW,
                            color: PennyColors.roseSoft.withValues(
                                alpha: _touchedIndex == null || isSel ? 1.0 : 0.45),
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4)),
                          ),
                        ],
                      );
                    }),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _IncomeExpenseExpandedDialog extends StatefulWidget {
  final List<MonthlyChartData> data;
  final String currencyCode;
  final String currencySymbol;
  final String title;
  final String subtitle;
  final int? initialIndex;

  const _IncomeExpenseExpandedDialog({
    required this.data,
    required this.currencyCode,
    required this.currencySymbol,
    required this.title,
    required this.subtitle,
    this.initialIndex,
  });

  @override
  State<_IncomeExpenseExpandedDialog> createState() =>
      _IncomeExpenseExpandedDialogState();
}

class _IncomeExpenseExpandedDialogState
    extends State<_IncomeExpenseExpandedDialog> {
  int? _sel;

  @override
  void initState() {
    super.initState();
    _sel = widget.initialIndex ??
        (widget.data.isNotEmpty ? widget.data.length - 1 : null);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    var maxVal = 100.0;
    for (final m in widget.data) {
      maxVal = math.max(maxVal, math.max(m.income, m.expenses));
    }
    maxVal *= 1.18;

    return _ExpandedGraphScaffold(
      title: widget.title,
      subtitle: widget.subtitle,
      chart: BarChart(
        duration: const Duration(milliseconds: 300),
        curve: kPennySpringCurve,
        BarChartData(
          maxY: maxVal,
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
            touchCallback: (event, response) {
              if (event is FlTapUpEvent) HapticFeedback.selectionClick();
              final idx = response?.spot?.touchedBarGroupIndex;
              if (idx != null) setState(() => _sel = idx);
            },
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                getTitlesWidget: (val, _) => Text(
                  formatCompactCurrency(val, widget.currencySymbol),
                  style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, _) {
                  final idx = val.toInt();
                  if (idx < 0 || idx >= widget.data.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      widget.data[idx].label,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: _sel == idx ? FontWeight.w900 : FontWeight.w500,
                        color: _sel == idx
                            ? PennyColors.emerald
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(widget.data.length, (i) {
            final d = widget.data[i];
            final active = _sel == i;
            final w = widget.data.length > 7 ? (active ? 10.0 : 7.0) : (active ? 16.0 : 12.0);
            return BarChartGroupData(
              x: i,
              barsSpace: 4,
              barRods: [
                BarChartRodData(
                  toY: d.income,
                  width: w,
                  color: PennyColors.emerald
                      .withValues(alpha: _sel == null || active ? 1.0 : 0.35),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(4)),
                ),
                BarChartRodData(
                  toY: d.expenses,
                  width: w,
                  color: PennyColors.roseSoft
                      .withValues(alpha: _sel == null || active ? 1.0 : 0.35),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ],
            );
          }),
        ),
      ),
      details: List.generate(widget.data.length, (i) {
        final rev = widget.data.length - 1 - i;
        final m = widget.data[rev];
        final active = _sel == rev;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: BouncyTapWrapper(
            onTap: () => setState(() => _sel = rev),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: active
                    ? PennyColors.emerald.withValues(alpha: 0.14)
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : Colors.black.withValues(alpha: 0.03)),
                border: Border.all(
                  color: active
                      ? PennyColors.emerald.withValues(alpha: 0.45)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      m.label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '+${formatCurrency(m.income, currencyCode: widget.currencyCode, symbol: widget.currencySymbol)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: PennyColors.emerald,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '-${formatCurrency(m.expenses, currencyCode: widget.currencyCode, symbol: widget.currencySymbol)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: PennyColors.roseSoft,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class CategoryDonutCard extends StatefulWidget {
  final List<CategorySpending> breakdown;
  final double totalExpense;
  final String currencySymbol;
  final String currencyCode;
  final String title;
  final String subtitle;
  final int animTrigger;

  const CategoryDonutCard({
    super.key,
    required this.breakdown,
    required this.totalExpense,
    required this.currencySymbol,
    required this.currencyCode,
    this.title = 'Expense Distribution',
    this.subtitle = 'Spending by category',
    this.animTrigger = 0,
  });

  @override
  State<CategoryDonutCard> createState() => _CategoryDonutCardState();
}

class _CategoryDonutCardState extends State<CategoryDonutCard>
    with SingleTickerProviderStateMixin {
  final _cardKey = GlobalKey();
  int? _touchedIndex;
  late final AnimationController _entryCtrl;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant CategoryDonutCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animTrigger != oldWidget.animTrigger) {
      _touchedIndex = null;
      _entryCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    super.dispose();
  }

  void _openExpanded(List<CategorySpending> items) {
    if (items.isEmpty) return;
    _openChartInPlace(
      context: context,
      cardKey: _cardKey,
      builder: (_) => _CategoryDonutExpandedDialog(
        items: items,
        totalExpense: widget.totalExpense,
        currencyCode: widget.currencyCode,
        currencySymbol: widget.currencySymbol,
        title: widget.title,
        subtitle: 'Tap any slice or category row to inspect',
        initialIndex: _touchedIndex,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = widget.breakdown.take(6).toList();
    final activeCat = (_touchedIndex != null &&
            _touchedIndex! >= 0 &&
            _touchedIndex! < items.length)
        ? items[_touchedIndex!]
        : null;

    return LiquidGlassCard(
      key: _cardKey,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openExpanded(widget.breakdown),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : PennyColors.lightText,
                        ),
                      ),
                      Text(
                        widget.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11, color: PennyColors.slateMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (items.isNotEmpty) _ExpandPill(onTap: () => _openExpanded(widget.breakdown)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            const SizedBox(
              height: 150,
              child: Center(
                child: Text(
                  'No expense records in this period',
                  style: TextStyle(fontSize: 12, color: PennyColors.slateMuted),
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 174,
              child: AnimatedBuilder(
                animation: _entryCtrl,
                builder: (context, _) {
                  final rawT = _entryCtrl.value;
                  final t = kPennySpringCurve.transform(rawT).clamp(0.0, 1.0);
                  final sum = items.fold<double>(0, (s, c) => s + c.amount);
                  final displaySum = sum > 0 ? sum : 1.0;
                  final remainder = (displaySum * (1.0 - t)).clamp(0.0, displaySum);
                  final scale = 0.78 + 0.22 * t;
                  final showRemainder = remainder > displaySum * 0.002;
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        duration: _entryCtrl.isAnimating
                            ? Duration.zero
                            : const Duration(milliseconds: 280),
                        curve: kPennySpringCurve,
                        PieChartData(
                          startDegreeOffset: -90 - (1.0 - t) * 45,
                          centerSpaceRadius: 50,
                          sectionsSpace: 3,
                          pieTouchData: PieTouchData(
                            touchCallback: (event, response) {
                              if (event is FlTapUpEvent) {
                                HapticFeedback.selectionClick();
                              }
                              final idx =
                                  response?.touchedSection?.touchedSectionIndex;
                              if (idx != null && idx >= 0 && idx < items.length) {
                                if (_touchedIndex != idx) {
                                  setState(() => _touchedIndex = idx);
                                }
                              }
                            },
                          ),
                          sections: [
                            ...List.generate(items.length, (i) {
                              final c = items[i];
                              final isSel = _touchedIndex == i;
                              final r = (isSel ? 34.0 : 25.0) * (0.65 + 0.35 * t);
                              return PieChartSectionData(
                                color: parseColorHex(c.colorHex),
                                value: math.max(0.01, c.amount * t),
                                radius: r,
                                showTitle: false,
                              );
                            }),
                            if (showRemainder)
                              PieChartSectionData(
                                color: Colors.transparent,
                                value: remainder,
                                radius: 22,
                                showTitle: false,
                              ),
                          ],
                        ),
                      ),
                      Opacity(
                        opacity: rawT.clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: scale,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                activeCat != null
                                    ? activeCat.categoryName.toUpperCase()
                                    : 'TOTAL',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: PennyColors.slateMuted,
                                ),
                              ),
                              Text(
                                formatCompactCurrency(
                                  (activeCat?.amount ?? widget.totalExpense) * t,
                                  widget.currencySymbol,
                                ),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: activeCat != null
                                      ? parseColorHex(activeCat.colorHex)
                                      : (isDark ? Colors.white : PennyColors.lightText),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(items.length, (i) {
              final c = items[i];
              final isSel = _touchedIndex == i;
              final col = parseColorHex(c.colorHex);
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _touchedIndex = isSel ? null : i);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: isSel ? col.withValues(alpha: 0.14) : Colors.transparent,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: col,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            c.categoryName,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          formatCurrency(c.amount,
                              currencyCode: widget.currencyCode,
                              symbol: widget.currencySymbol),
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 34,
                          child: Text(
                            '${c.percentage.round()}%',
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 11,
                              color: PennyColors.slateMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _CategoryDonutExpandedDialog extends StatefulWidget {
  final List<CategorySpending> items;
  final double totalExpense;
  final String currencyCode;
  final String currencySymbol;
  final String title;
  final String subtitle;
  final int? initialIndex;

  const _CategoryDonutExpandedDialog({
    required this.items,
    required this.totalExpense,
    required this.currencyCode,
    required this.currencySymbol,
    required this.title,
    required this.subtitle,
    this.initialIndex,
  });

  @override
  State<_CategoryDonutExpandedDialog> createState() =>
      _CategoryDonutExpandedDialogState();
}

class _CategoryDonutExpandedDialogState
    extends State<_CategoryDonutExpandedDialog> {
  int? _sel;

  @override
  void initState() {
    super.initState();
    _sel = widget.initialIndex ?? (widget.items.isNotEmpty ? 0 : null);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final active =
        (_sel != null && _sel! >= 0 && _sel! < widget.items.length)
            ? widget.items[_sel!]
            : null;

    return _ExpandedGraphScaffold(
      title: widget.title,
      subtitle: widget.subtitle,
      chart: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            duration: const Duration(milliseconds: 280),
            curve: kPennySpringCurve,
            PieChartData(
              centerSpaceRadius: 58,
              sectionsSpace: 3,
              pieTouchData: PieTouchData(
                touchCallback: (event, response) {
                  if (event is FlTapUpEvent) HapticFeedback.selectionClick();
                  final idx = response?.touchedSection?.touchedSectionIndex;
                  if (idx != null && idx >= 0 && idx < widget.items.length) {
                    setState(() => _sel = idx);
                  }
                },
              ),
              sections: List.generate(widget.items.length, (i) {
                final c = widget.items[i];
                final isSel = _sel == i;
                return PieChartSectionData(
                  color: parseColorHex(c.colorHex),
                  value: c.amount,
                  radius: isSel ? 42 : 30,
                  showTitle: false,
                );
              }),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                active != null ? active.categoryName : 'All Expenses',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: PennyColors.slateMuted,
                ),
              ),
              Text(
                formatCompactCurrency(
                  active?.amount ?? widget.totalExpense,
                  widget.currencySymbol,
                ),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: active != null
                      ? parseColorHex(active.colorHex)
                      : (isDark ? Colors.white : PennyColors.lightText),
                ),
              ),
              if (active != null)
                Text(
                  '${active.percentage.toStringAsFixed(1)}% • ${active.transactionCount} tx',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: PennyColors.slateMuted,
                  ),
                ),
            ],
          ),
        ],
      ),
      details: List.generate(widget.items.length, (i) {
        final c = widget.items[i];
        final activeRow = _sel == i;
        final col = parseColorHex(c.colorHex);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: BouncyTapWrapper(
            onTap: () => setState(() => _sel = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: activeRow
                    ? col.withValues(alpha: 0.16)
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : Colors.black.withValues(alpha: 0.03)),
                border: Border.all(
                  color: activeRow ? col.withValues(alpha: 0.50) : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: col),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      c.categoryName,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            activeRow ? FontWeight.w900 : FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${formatCurrency(c.amount, currencyCode: widget.currencyCode, symbol: widget.currencySymbol)} (${c.percentage.round()}%)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class SpendingAreaCard extends StatefulWidget {
  final List<MonthlyChartData> data;
  final String currencySymbol;
  final String currencyCode;
  final Color accentColor;
  final String title;
  final String subtitle;
  final int animTrigger;

  const SpendingAreaCard({
    super.key,
    required this.data,
    required this.currencySymbol,
    required this.currencyCode,
    this.accentColor = PennyColors.emerald,
    this.title = 'Monthly Spending Trend',
    this.subtitle = 'Outflow velocity over recent months',
    this.animTrigger = 0,
  });

  @override
  State<SpendingAreaCard> createState() => _SpendingAreaCardState();
}

class _SpendingAreaCardState extends State<SpendingAreaCard>
    with SingleTickerProviderStateMixin {
  final _cardKey = GlobalKey();
  int? _touchedIndex;
  late final AnimationController _entryCtrl;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 980),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant SpendingAreaCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animTrigger != oldWidget.animTrigger) {
      _touchedIndex = null;
      _entryCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    super.dispose();
  }

  void _openExpanded() {
    _openChartInPlace(
      context: context,
      cardKey: _cardKey,
      builder: (_) => _SpendingAreaExpandedDialog(
        data: widget.data,
        currencyCode: widget.currencyCode,
        currencySymbol: widget.currencySymbol,
        accentColor: widget.accentColor,
        title: widget.title,
        subtitle: widget.subtitle,
        initialIndex: _touchedIndex,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    var maxVal = 100.0;
    for (final m in widget.data) {
      maxVal = math.max(maxVal, m.expenses);
    }
    maxVal *= 1.18;

    final selected = (_touchedIndex != null &&
            _touchedIndex! >= 0 &&
            _touchedIndex! < widget.data.length)
        ? widget.data[_touchedIndex!]
        : null;

    return LiquidGlassCard(
      key: _cardKey,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _openExpanded,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : PennyColors.lightText,
                        ),
                      ),
                      Text(
                        selected != null
                            ? '${selected.label}: ${formatCurrency(selected.expenses, currencyCode: widget.currencyCode, symbol: widget.currencySymbol)}'
                            : widget.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: selected != null ? FontWeight.w800 : FontWeight.w500,
                          color: selected != null
                              ? widget.accentColor
                              : PennyColors.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _ExpandPill(onTap: _openExpanded),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 190,
            child: AnimatedBuilder(
              animation: _entryCtrl,
              builder: (context, _) {
                final t = _entryCtrl.value;
                return LineChart(
                  duration: _entryCtrl.isAnimating
                      ? Duration.zero
                      : const Duration(milliseconds: 280),
                  curve: kPennySpringCurve,
                  LineChartData(
                    minY: 0,
                    maxY: maxVal,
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
                    lineTouchData: LineTouchData(
                      touchCallback: (event, response) {
                        if (event is FlTapUpEvent) HapticFeedback.selectionClick();
                        final spots = response?.lineBarSpots;
                        if (spots != null && spots.isNotEmpty) {
                          final idx = spots.first.x.toInt();
                          if (_touchedIndex != idx) {
                            setState(() => _touchedIndex = idx);
                          }
                        }
                      },
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (_) =>
                            isDark ? const Color(0xFF0F172A) : Colors.white,
                        getTooltipItems: (spots) => spots.map((s) {
                          final m = widget.data[s.x.toInt()];
                          return LineTooltipItem(
                            '${m.label}: ${formatCurrency(m.expenses, currencyCode: widget.currencyCode, symbol: widget.currencySymbol)}',
                            TextStyle(
                              color: widget.accentColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles:
                          const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles:
                          const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 44,
                          getTitlesWidget: (val, _) => Text(
                            formatCompactCurrency(val, widget.currencySymbol),
                            style: const TextStyle(
                                fontSize: 10, color: Color(0xFF94A3B8)),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          getTitlesWidget: (val, _) {
                            final idx = val.toInt();
                            if (idx < 0 || idx >= widget.data.length) {
                              return const SizedBox.shrink();
                            }
                            if (widget.data.length > 7 && idx % 2 != 0) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                widget.data[idx].label,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: _touchedIndex == idx
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: _touchedIndex == idx
                                      ? widget.accentColor
                                      : const Color(0xFF94A3B8),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        isCurved: true,
                        color: widget.accentColor,
                        barWidth: 2.8,
                        dotData: FlDotData(
                          show: true,
                          checkToShowDot: (spot, _) =>
                              _touchedIndex == spot.x.toInt(),
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              widget.accentColor.withValues(alpha: 0.36 * t),
                              widget.accentColor.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                        spots: List.generate(widget.data.length, (i) {
                          final stagger = widget.data.length <= 1
                              ? 0.0
                              : (i / (widget.data.length - 1)) * 0.40;
                          final frac = kPennySpringCurve.transform(
                            ((t - stagger) / 0.60).clamp(0.0, 1.0),
                          );
                          return FlSpot(i.toDouble(), widget.data[i].expenses * frac);
                        }),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SpendingAreaExpandedDialog extends StatefulWidget {
  final List<MonthlyChartData> data;
  final String currencyCode;
  final String currencySymbol;
  final Color accentColor;
  final String title;
  final String subtitle;
  final int? initialIndex;

  const _SpendingAreaExpandedDialog({
    required this.data,
    required this.currencyCode,
    required this.currencySymbol,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    this.initialIndex,
  });

  @override
  State<_SpendingAreaExpandedDialog> createState() =>
      _SpendingAreaExpandedDialogState();
}

class _SpendingAreaExpandedDialogState
    extends State<_SpendingAreaExpandedDialog> {
  int? _sel;

  @override
  void initState() {
    super.initState();
    _sel = widget.initialIndex ??
        (widget.data.isNotEmpty ? widget.data.length - 1 : null);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    var maxVal = 100.0;
    for (final m in widget.data) {
      maxVal = math.max(maxVal, m.expenses);
    }
    maxVal *= 1.18;

    return _ExpandedGraphScaffold(
      title: widget.title,
      subtitle: widget.subtitle,
      chart: LineChart(
        duration: const Duration(milliseconds: 280),
        curve: kPennySpringCurve,
        LineChartData(
          minY: 0,
          maxY: maxVal,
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
          lineTouchData: LineTouchData(
            touchCallback: (event, response) {
              if (event is FlTapUpEvent) HapticFeedback.selectionClick();
              final spots = response?.lineBarSpots;
              if (spots != null && spots.isNotEmpty) {
                setState(() => _sel = spots.first.x.toInt());
              }
            },
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                getTitlesWidget: (val, _) => Text(
                  formatCompactCurrency(val, widget.currencySymbol),
                  style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (val, _) {
                  final idx = val.toInt();
                  if (idx < 0 || idx >= widget.data.length) {
                    return const SizedBox.shrink();
                  }
                  if (widget.data.length > 7 && idx % 2 != 0) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      widget.data[idx].label,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: _sel == idx ? FontWeight.w800 : FontWeight.w500,
                        color: _sel == idx
                            ? widget.accentColor
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              isCurved: true,
              color: widget.accentColor,
              barWidth: 3.2,
              dotData: FlDotData(
                show: true,
                checkToShowDot: (spot, _) => _sel == spot.x.toInt(),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    widget.accentColor.withValues(alpha: 0.36),
                    widget.accentColor.withValues(alpha: 0.0),
                  ],
                ),
              ),
              spots: List.generate(
                widget.data.length,
                (i) => FlSpot(i.toDouble(), widget.data[i].expenses),
              ),
            ),
          ],
        ),
      ),
      details: List.generate(widget.data.length, (i) {
        final rev = widget.data.length - 1 - i;
        final m = widget.data[rev];
        final active = _sel == rev;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: BouncyTapWrapper(
            onTap: () => setState(() => _sel = rev),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: active
                    ? widget.accentColor.withValues(alpha: 0.14)
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : Colors.black.withValues(alpha: 0.03)),
                border: Border.all(
                  color: active
                      ? widget.accentColor.withValues(alpha: 0.45)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    m.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                    ),
                  ),
                  Text(
                    formatCurrency(m.expenses,
                        currencyCode: widget.currencyCode,
                        symbol: widget.currencySymbol),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: widget.accentColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class NetSavingsBarCard extends StatefulWidget {
  final List<MonthlyChartData> data;
  final String currencyCode;
  final String symbol;
  final int animTrigger;

  const NetSavingsBarCard({
    super.key,
    required this.data,
    required this.currencyCode,
    required this.symbol,
    this.animTrigger = 0,
  });

  @override
  State<NetSavingsBarCard> createState() => _NetSavingsBarCardState();
}

class _NetSavingsBarCardState extends State<NetSavingsBarCard>
    with SingleTickerProviderStateMixin {
  final _cardKey = GlobalKey();
  int? _touchedIndex;
  late final AnimationController _entryCtrl;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant NetSavingsBarCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animTrigger != oldWidget.animTrigger) {
      _touchedIndex = null;
      _entryCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    super.dispose();
  }

  void _openExpanded() {
    _openChartInPlace(
      context: context,
      cardKey: _cardKey,
      builder: (_) => _NetSavingsExpandedDialog(
        data: widget.data,
        currencyCode: widget.currencyCode,
        symbol: widget.symbol,
        initialIndex: _touchedIndex,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    var minY = 0.0;
    var maxY = 100.0;
    for (final m in widget.data) {
      minY = math.min(minY, m.savings);
      maxY = math.max(maxY, m.savings);
    }
    maxY = maxY * 1.15;
    if (minY < 0) minY = minY * 1.15;

    final selected = (_touchedIndex != null &&
            _touchedIndex! >= 0 &&
            _touchedIndex! < widget.data.length)
        ? widget.data[_touchedIndex!]
        : null;

    return LiquidGlassCard(
      key: _cardKey,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _openExpanded,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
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
                      Text(
                        selected != null
                            ? '${selected.label}: ${formatCurrency(selected.savings, currencyCode: widget.currencyCode, symbol: widget.symbol)}'
                            : 'Savings retention trend across 12 months',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: selected != null ? FontWeight.w800 : FontWeight.w500,
                          color: selected != null
                              ? (selected.savings >= 0 ? PennyColors.teal : PennyColors.rose)
                              : PennyColors.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _ExpandPill(onTap: _openExpanded),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 190,
            child: AnimatedBuilder(
              animation: _entryCtrl,
              builder: (context, _) {
                final t = _entryCtrl.value;
                return BarChart(
                  duration: _entryCtrl.isAnimating
                      ? Duration.zero
                      : const Duration(milliseconds: 280),
                  curve: kPennySpringCurve,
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
                      touchCallback: (event, response) {
                        if (event is FlTapUpEvent) HapticFeedback.selectionClick();
                        final idx = response?.spot?.touchedBarGroupIndex;
                        if (idx != _touchedIndex) {
                          setState(() => _touchedIndex = idx);
                        }
                      },
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) =>
                            isDark ? const Color(0xFF0F172A) : Colors.white,
                        getTooltipItem: (group, _, rod, _) {
                          final m = widget.data[group.x];
                          return BarTooltipItem(
                            '${m.label}\n${formatCurrency(m.savings, currencyCode: widget.currencyCode, symbol: widget.symbol)}',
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
                      topTitles:
                          const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles:
                          const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 44,
                          getTitlesWidget: (val, _) => Text(
                            formatCompactCurrency(val, widget.symbol),
                            style: const TextStyle(
                                fontSize: 10, color: Color(0xFF94A3B8)),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (val, _) {
                            final idx = val.toInt();
                            if (idx < 0 || idx >= widget.data.length || idx % 2 != 0) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                widget.data[idx].label,
                                style: const TextStyle(
                                    fontSize: 9.5, color: Color(0xFF94A3B8)),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(widget.data.length, (i) {
                      final val = widget.data[i].savings;
                      final isSel = _touchedIndex == i;
                      final stagger = widget.data.length <= 1
                          ? 0.0
                          : (i / (widget.data.length - 1)) * 0.36;
                      final frac = kPennySpringCurve.transform(
                        ((t - stagger) / 0.62).clamp(0.0, 1.0),
                      );
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: val * frac,
                            width: isSel ? 13 : 10,
                            color: (val >= 0 ? PennyColors.teal : PennyColors.roseSoft)
                                .withValues(
                                    alpha: _touchedIndex == null || isSel ? 1.0 : 0.45),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      );
                    }),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NetSavingsExpandedDialog extends StatefulWidget {
  final List<MonthlyChartData> data;
  final String currencyCode;
  final String symbol;
  final int? initialIndex;

  const _NetSavingsExpandedDialog({
    required this.data,
    required this.currencyCode,
    required this.symbol,
    this.initialIndex,
  });

  @override
  State<_NetSavingsExpandedDialog> createState() =>
      _NetSavingsExpandedDialogState();
}

class _NetSavingsExpandedDialogState extends State<_NetSavingsExpandedDialog> {
  int? _sel;

  @override
  void initState() {
    super.initState();
    _sel = widget.initialIndex ??
        (widget.data.isNotEmpty ? widget.data.length - 1 : null);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    var minY = 0.0;
    var maxY = 100.0;
    for (final m in widget.data) {
      minY = math.min(minY, m.savings);
      maxY = math.max(maxY, m.savings);
    }
    maxY *= 1.15;
    if (minY < 0) minY *= 1.15;

    return _ExpandedGraphScaffold(
      title: 'Monthly Net Savings',
      subtitle: 'Tap any bar or month row below',
      chart: BarChart(
        duration: const Duration(milliseconds: 280),
        curve: kPennySpringCurve,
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
            touchCallback: (event, response) {
              if (event is FlTapUpEvent) HapticFeedback.selectionClick();
              final idx = response?.spot?.touchedBarGroupIndex;
              if (idx != null) setState(() => _sel = idx);
            },
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                getTitlesWidget: (val, _) => Text(
                  formatCompactCurrency(val, widget.symbol),
                  style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, _) {
                  final idx = val.toInt();
                  if (idx < 0 || idx >= widget.data.length || idx % 2 != 0) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      widget.data[idx].label,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: _sel == idx ? FontWeight.w800 : FontWeight.w500,
                        color: _sel == idx
                            ? PennyColors.teal
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(widget.data.length, (i) {
            final val = widget.data[i].savings;
            final active = _sel == i;
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: val,
                  width: active ? 14 : 10,
                  color: (val >= 0 ? PennyColors.teal : PennyColors.roseSoft)
                      .withValues(alpha: _sel == null || active ? 1.0 : 0.4),
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            );
          }),
        ),
      ),
      details: List.generate(widget.data.length, (i) {
        final rev = widget.data.length - 1 - i;
        final m = widget.data[rev];
        final active = _sel == rev;
        final col = m.savings >= 0 ? PennyColors.teal : PennyColors.roseSoft;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: BouncyTapWrapper(
            onTap: () => setState(() => _sel = rev),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: active
                    ? col.withValues(alpha: 0.14)
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : Colors.black.withValues(alpha: 0.03)),
                border: Border.all(
                  color: active ? col.withValues(alpha: 0.45) : Colors.transparent,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    m.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                    ),
                  ),
                  Text(
                    formatCurrency(m.savings,
                        currencyCode: widget.currencyCode, symbol: widget.symbol),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: col,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
