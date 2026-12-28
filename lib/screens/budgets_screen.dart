import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../constants/default_data.dart';
import '../models/models.dart';
import '../services/formatters.dart';
import '../state/app_state.dart';
import '../theme/liquid_glass.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sym = state.settings.currencySymbol;
    final code = state.settings.currency;

    final utils = state.budgetUtilizations;
    BudgetUtilization? overall;
    for (final u in utils) {
      if (u.budget.categoryId == null || u.budget.categoryId!.isEmpty) {
        overall = u;
        break;
      }
    }
    final categoryBudgets = utils
        .where((u) => u.budget.categoryId != null && u.budget.categoryId!.isNotEmpty)
        .toList();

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
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Budgets & Limits',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : PennyColors.lightText,
                    ),
                  ),
                  const Text(
                    'Guard against overspending automatically',
                    style: TextStyle(fontSize: 11.5, color: PennyColors.slateMuted),
                  ),
                ],
              ),
            ),
            BouncyTapWrapper(
              onTap: () => _openBudgetModal(context, null),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    colors: [PennyColors.emeraldDark, PennyColors.teal],
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.add_rounded, color: Colors.white, size: 17),
                    SizedBox(width: 4),
                    Text(
                      'Create Budget',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (overall != null) ...[
          _OverallBudgetHeroCard(
            item: overall,
            currencyCode: code,
            symbol: sym,
            onEdit: () => _openBudgetModal(context, overall!.budget),
            onDelete: () => _confirmDelete(context, state, overall!),
          ),
          const SizedBox(height: 16),
        ],

        if (utils.isEmpty)
          LiquidGlassCard(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
            child: Column(
              children: [
                const Icon(Icons.tune_rounded, size: 42, color: PennyColors.emerald),
                const SizedBox(height: 10),
                Text(
                  'No budgets set for this month',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : PennyColors.lightText,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Create an overall monthly cap or category limits to receive smart alerts.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: PennyColors.slateMuted),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: PennyColors.emeraldDark,
                  ),
                  onPressed: () => _openBudgetModal(context, null),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Configure Budget'),
                ),
              ],
            ),
          )
        else
          ...categoryBudgets.map((item) {
            final col = _progressColor(item.percent);
            final catCol = item.category != null
                ? parseColorHex(item.category!.colorHex)
                : PennyColors.emeraldDark;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: LiquidGlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: catCol,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            iconDataForName(item.category?.icon ?? 'Tag'),
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.category?.name ?? 'Category Budget',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              _StatusBadge(percent: item.percent),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => _openBudgetModal(context, item.budget),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                        ),
                        IconButton(
                          onPressed: () => _confirmDelete(context, state, item),
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 18, color: PennyColors.rose),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (item.percent / 100).clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor: isDark
                            ? Colors.white.withValues(alpha: 0.10)
                            : const Color(0xFFE2E8F0),
                        valueColor: AlwaysStoppedAnimation<Color>(col),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'Spent ${formatCurrency(item.spent, currencyCode: code, symbol: sym)} / ${formatCurrency(item.limit, currencyCode: code, symbol: sym)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            item.remaining >= 0
                                ? '${formatCurrency(item.remaining, currencyCode: code, symbol: sym)} left'
                                : '${formatCurrency(item.remaining.abs(), currencyCode: code, symbol: sym)} over',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: item.remaining >= 0
                                  ? PennyColors.emerald
                                  : PennyColors.rose,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
      ),
    );
  }

  void _openBudgetModal(BuildContext context, BudgetModel? editing) {
    showPennySmoothSheet<void>(
      context: context,
      builder: (_) => _BudgetFormSheet(editingBudget: editing),
    );
  }

  void _confirmDelete(
      BuildContext context, AppState state, BudgetUtilization util) {
    final name = util.category?.name ?? 'Overall Monthly Limit';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Remove Budget', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text('Delete spending budget for "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: PennyColors.rose),
            onPressed: () {
              state.deleteBudget(util.budget.id);
              Navigator.pop(ctx);
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  static Color _progressColor(double percent) {
    if (percent >= 100) return PennyColors.rose;
    if (percent >= 90) return PennyColors.orange;
    if (percent >= 75) return PennyColors.amber;
    if (percent >= 50) return PennyColors.blue;
    return PennyColors.emerald;
  }
}

class _OverallBudgetHeroCard extends StatelessWidget {
  final BudgetUtilization item;
  final String currencyCode;
  final String symbol;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _OverallBudgetHeroCard({
    required this.item,
    required this.currencyCode,
    required this.symbol,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final col = BudgetsScreen._progressColor(item.percent);

    return LiquidGlassCard(
      borderColor: PennyColors.emerald.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: PennyColors.emeraldDark,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.tune_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overall Monthly Limit',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : PennyColors.lightText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    _StatusBadge(percent: item.percent),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 19),
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 19, color: PennyColors.rose),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MiniMetric(
                  label: 'CAP',
                  value: formatCurrency(item.limit,
                      currencyCode: currencyCode, symbol: symbol),
                ),
              ),
              Expanded(
                child: _MiniMetric(
                  label: 'SPENT',
                  value: formatCurrency(item.spent,
                      currencyCode: currencyCode, symbol: symbol),
                ),
              ),
              Expanded(
                child: _MiniMetric(
                  label: item.remaining >= 0 ? 'REMAINING' : 'OVER',
                  value: formatCurrency(item.remaining.abs(),
                      currencyCode: currencyCode, symbol: symbol),
                  valueColor: item.remaining >= 0
                      ? PennyColors.emerald
                      : PennyColors.rose,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (item.percent / 100).clamp(0.0, 1.0),
              minHeight: 9,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(col),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _MiniMetric({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return LiquidGlassPill(
      padding: const EdgeInsets.all(10),
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: PennyColors.slateMuted,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final double percent;
  const _StatusBadge({required this.percent});

  @override
  Widget build(BuildContext context) {
    late final Color col;
    late final String label;
    if (percent >= 100) {
      col = PennyColors.rose;
      label = 'Budget Exceeded';
    } else if (percent >= 90) {
      col = PennyColors.orange;
      label = 'High Alert (90%+)';
    } else if (percent >= 75) {
      col = PennyColors.amber;
      label = 'Warning (75%+)';
    } else if (percent >= 50) {
      col = PennyColors.blue;
      label = 'Update (50%+)';
    } else {
      col = PennyColors.emerald;
      label = 'On Track';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: col.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: col,
        ),
      ),
    );
  }
}

class _BudgetFormSheet extends StatefulWidget {
  final BudgetModel? editingBudget;
  const _BudgetFormSheet({this.editingBudget});

  @override
  State<_BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends State<_BudgetFormSheet> {
  String _categoryId = '';
  final _amountCtrl = TextEditingController();
  int _month = DateTime.now().month;
  int _year = DateTime.now().year;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.editingBudget;
    if (e != null) {
      _categoryId = e.categoryId ?? '';
      _amountCtrl.text = e.amount.toStringAsFixed(0);
      _month = e.month;
      _year = e.year;
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final amt = double.tryParse(_amountCtrl.text.trim());
    if (amt == null || amt <= 0) {
      setState(() => _error = 'Enter a valid positive budget limit.');
      return;
    }
    final state = context.read<AppState>();
    if (widget.editingBudget != null) {
      state.updateBudget(
        widget.editingBudget!.copyWith(
          categoryId: _categoryId.isEmpty ? null : _categoryId,
          clearCategory: _categoryId.isEmpty,
          amount: amt,
          month: _month,
          year: _year,
        ),
      );
    } else {
      state.addBudget(
        categoryId: _categoryId.isEmpty ? null : _categoryId,
        amount: amt,
        month: _month,
        year: _year,
      );
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final expCats =
        state.categories.where((c) => c.type == TransactionType.expense).toList();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LiquidGlassCard(
          borderRadius: BorderRadius.circular(28),
          padding: const EdgeInsets.all(20),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.editingBudget != null
                          ? 'Edit Budget Limit'
                          : 'Configure Budget',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _categoryId,
                  decoration: liquidInputDecoration(context, hint: 'Target')
                      .copyWith(labelText: 'Budget Target'),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text(
                        'Overall Total Monthly Budget',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ...expCats.map(
                      (c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          c.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _categoryId = v ?? ''),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: liquidInputDecoration(
                    context,
                    hint: '25000',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 14, right: 6, top: 13),
                      child: Text(
                        state.settings.currencySymbol,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: PennyColors.emerald,
                        ),
                      ),
                    ),
                  ).copyWith(labelText: 'Monthly Limit'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!,
                      style: const TextStyle(color: PennyColors.rose, fontSize: 12)),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        isExpanded: true,
                        initialValue: _month,
                        decoration: liquidInputDecoration(context, hint: 'Month')
                            .copyWith(labelText: 'Month'),
                        items: List.generate(
                          12,
                          (i) => DropdownMenuItem(
                            value: i + 1,
                            child: Text(
                              _monthName(i + 1),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        onChanged: (v) => setState(() => _month = v ?? _month),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        isExpanded: true,
                        initialValue: _year,
                        decoration: liquidInputDecoration(context, hint: 'Year')
                            .copyWith(labelText: 'Year'),
                        items: [
                          DateTime.now().year - 1,
                          DateTime.now().year,
                          DateTime.now().year + 1,
                        ]
                            .map((y) => DropdownMenuItem(
                                value: y,
                                child: Text('$y', maxLines: 1)))
                            .toList(),
                        onChanged: (v) => setState(() => _year = v ?? _year),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                BouncyTapWrapper(
                  onTap: _save,
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        colors: [PennyColors.emeraldDark, PennyColors.teal],
                      ),
                    ),
                    child: const Text(
                      'Save Budget',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _monthName(int m) {
    const names = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return names[(m - 1).clamp(0, 11)];
  }
}
