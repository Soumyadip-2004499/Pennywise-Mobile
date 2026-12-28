import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../constants/default_data.dart';
import '../models/models.dart';
import '../services/formatters.dart';
import '../state/app_state.dart';
import '../theme/liquid_glass.dart';

class TransactionsScreen extends StatefulWidget {
  final void Function(TransactionModel tx) onEditTransaction;
  final VoidCallback onAddTransaction;

  const TransactionsScreen({
    super.key,
    required this.onEditTransaction,
    required this.onAddTransaction,
  });

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _searchCtrl = TextEditingController();
  String _typeFilter = 'all'; // all | expense | income
  String _categoryFilter = '';
  String _paymentFilter = '';
  String _sortBy = 'date-desc'; // date-desc | date-asc | amount-desc | amount-asc

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _resetFilters() {
    setState(() {
      _searchCtrl.clear();
      _typeFilter = 'all';
      _categoryFilter = '';
      _paymentFilter = '';
      _sortBy = 'date-desc';
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final catMap = {for (final c in state.categories) c.id: c};
    final baseList = state.filteredTransactions;

    final query = _searchCtrl.text.trim().toLowerCase();
    final results = baseList.where((t) {
      if (_typeFilter != 'all' && t.type.name != _typeFilter) return false;
      if (_categoryFilter.isNotEmpty && t.categoryId != _categoryFilter) return false;
      if (_paymentFilter.isNotEmpty && t.paymentMethod.wireValue != _paymentFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final inTitle = t.title.toLowerCase().contains(query);
        final inNotes = (t.notes ?? '').toLowerCase().contains(query);
        final catName = (catMap[t.categoryId]?.name ?? '').toLowerCase();
        if (!inTitle && !inNotes && !catName.contains(query)) return false;
      }
      return true;
    }).toList();

    results.sort((a, b) {
      switch (_sortBy) {
        case 'date-asc':
          return a.date.compareTo(b.date);
        case 'amount-desc':
          return b.amount.compareTo(a.amount);
        case 'amount-asc':
          return a.amount.compareTo(b.amount);
        case 'date-desc':
        default:
          return b.date.compareTo(a.date);
      }
    });

    final isFiltered = query.isNotEmpty ||
        _typeFilter != 'all' ||
        _categoryFilter.isNotEmpty ||
        _paymentFilter.isNotEmpty ||
        _sortBy != 'date-desc';

    // Group by date
    final grouped = <String, List<TransactionModel>>{};
    for (final t in results) {
      grouped.putIfAbsent(t.date, () => []).add(t);
    }
    final sortedDates = grouped.keys.toList()
      ..sort((a, b) => _sortBy == 'date-asc' ? a.compareTo(b) : b.compareTo(a));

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
        // Search & Filter Card
        LiquidGlassCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: liquidInputDecoration(
                        context,
                        hint: 'Search title, notes, category...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                        suffixIcon: query.isNotEmpty
                            ? IconButton(
                                onPressed: () => setState(() => _searchCtrl.clear()),
                                icon: const Icon(Icons.close_rounded, size: 16),
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  BouncyTapWrapper(
                    onTap: () => state.exportCsvAndShare(results),
                    child: LiquidGlassPill(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 13),
                      borderRadius: BorderRadius.circular(14),
                      child: const Row(
                        children: [
                          Icon(Icons.download_rounded,
                              size: 16, color: PennyColors.emerald),
                          SizedBox(width: 4),
                          Text(
                            'CSV',
                            style: TextStyle(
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
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _DropdownChip(
                      label: _typeFilter == 'all'
                          ? 'All Types'
                          : (_typeFilter == 'expense' ? 'Expenses' : 'Income'),
                      onTap: () => _cycleType(),
                    ),
                    const SizedBox(width: 8),
                    _DropdownChip(
                      label: _categoryFilter.isEmpty
                          ? 'All Categories'
                          : (catMap[_categoryFilter]?.name ?? 'Category'),
                      onTap: () => _pickCategoryFilter(state.categories),
                    ),
                    const SizedBox(width: 8),
                    _DropdownChip(
                      label: _paymentFilter.isEmpty
                          ? 'All Methods'
                          : PaymentMethodX.fromWire(_paymentFilter).label,
                      onTap: _pickPaymentFilter,
                    ),
                    const SizedBox(width: 8),
                    _DropdownChip(
                      label: _sortLabel(_sortBy),
                      onTap: _pickSortOrder,
                    ),
                    if (isFiltered) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _resetFilters,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: PennyColors.rose.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Reset',
                            style: TextStyle(
                              color: PennyColors.rose,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${results.length} of ${baseList.length} records',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: PennyColors.slateMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (results.isEmpty)
          LiquidGlassCard(
            padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 20),
            child: Column(
              children: [
                const Icon(Icons.receipt_long_rounded,
                    size: 42, color: PennyColors.emerald),
                const SizedBox(height: 10),
                Text(
                  'No transactions found',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : PennyColors.lightText,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Adjust your filters or add a new transaction.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: PennyColors.slateMuted),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: PennyColors.emeraldDark,
                  ),
                  onPressed: widget.onAddTransaction,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add Transaction'),
                ),
              ],
            ),
          )
        else
          ...sortedDates.map((dateStr) {
            final dayList = grouped[dateStr]!;
            final dayInc = dayList
                .where((t) => t.type == TransactionType.income)
                .fold<double>(0, (s, t) => s + t.amount);
            final dayExp = dayList
                .where((t) => t.type == TransactionType.expense)
                .fold<double>(0, (s, t) => s + t.amount);

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today_rounded,
                                  size: 13, color: PennyColors.emerald),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  _friendlyDateHeader(
                                    dateStr,
                                    state.settings.dateFormat,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: PennyColors.slateMuted,
                                  ),
                                ),
                              ),
                              Text(
                                ' (${dayList.length})',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: PennyColors.slateMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          children: [
                            if (dayInc > 0)
                              Text(
                                '+${formatCurrency(dayInc, currencyCode: state.settings.currency, symbol: state.settings.currencySymbol)}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: PennyColors.emerald,
                                ),
                              ),
                            if (dayInc > 0 && dayExp > 0)
                              const SizedBox(width: 8),
                            if (dayExp > 0)
                              Text(
                                '-${formatCurrency(dayExp, currencyCode: state.settings.currency, symbol: state.settings.currencySymbol)}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: PennyColors.slateMuted,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  LiquidGlassCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: List.generate(dayList.length, (i) {
                        final tx = dayList[i];
                        final cat = catMap[tx.categoryId];
                        final col = cat != null
                            ? parseColorHex(cat.colorHex)
                            : PennyColors.slateMuted;
                        final isInc = tx.type == TransactionType.income;

                        return Column(
                          children: [
                            if (i > 0)
                              Divider(
                                height: 1,
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.06)
                                    : Colors.black.withValues(alpha: 0.05),
                              ),
                            ListTile(
                              onTap: () => widget.onEditTransaction(tx),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              leading: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: col,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(
                                  iconDataForName(cat?.icon ?? 'MoreHorizontal'),
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                tx.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${cat?.name ?? 'Other'} • ${tx.paymentMethod.label}${tx.notes != null && tx.notes!.isNotEmpty ? ' • ${tx.notes}' : ''}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: PennyColors.slateMuted,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${isInc ? '+' : '-'}${formatCurrency(tx.amount, currencyCode: state.settings.currency, symbol: state.settings.currencySymbol)}',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w900,
                                          color: isInc
                                              ? PennyColors.emerald
                                              : (isDark
                                                  ? Colors.white
                                                  : PennyColors.lightText),
                                        ),
                                      ),
                                      Text(
                                        tx.type.name.toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          color: PennyColors.slateMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    onPressed: () =>
                                        _confirmDelete(context, state, tx),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: PennyColors.rose,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
      ),
    );
  }

  void _cycleType() {
    setState(() {
      if (_typeFilter == 'all') {
        _typeFilter = 'expense';
      } else if (_typeFilter == 'expense') {
        _typeFilter = 'income';
      } else {
        _typeFilter = 'all';
      }
    });
  }

  void _pickCategoryFilter(List<CategoryModel> categories) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('All Categories'),
              onTap: () {
                setState(() => _categoryFilter = '');
                Navigator.pop(ctx);
              },
            ),
            ...categories.map(
              (c) => ListTile(
                leading: CircleAvatar(
                  backgroundColor: parseColorHex(c.colorHex),
                  radius: 14,
                  child: Icon(iconDataForName(c.icon), size: 15, color: Colors.white),
                ),
                title: Text('${c.name} (${c.type.name})'),
                onTap: () {
                  setState(() => _categoryFilter = c.id);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _pickPaymentFilter() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('All Payment Methods'),
              onTap: () {
                setState(() => _paymentFilter = '');
                Navigator.pop(ctx);
              },
            ),
            ...PaymentMethod.values.map(
              (pm) => ListTile(
                title: Text(pm.label),
                onTap: () {
                  setState(() => _paymentFilter = pm.wireValue);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _pickSortOrder() {
    const opts = [
      ('date-desc', 'Newest First'),
      ('date-asc', 'Oldest First'),
      ('amount-desc', 'Highest Amount'),
      ('amount-asc', 'Lowest Amount'),
    ];
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: opts
              .map(
                (o) => ListTile(
                  title: Text(o.$2),
                  trailing: _sortBy == o.$1
                      ? const Icon(Icons.check_rounded, color: PennyColors.emerald)
                      : null,
                  onTap: () {
                    setState(() => _sortBy = o.$1);
                    Navigator.pop(ctx);
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  static String _sortLabel(String s) {
    switch (s) {
      case 'date-asc':
        return 'Oldest';
      case 'amount-desc':
        return 'Highest';
      case 'amount-asc':
        return 'Lowest';
      case 'date-desc':
      default:
        return 'Newest';
    }
  }

  String _friendlyDateHeader(String dateStr, String fmt) {
    try {
      final dt = DateTime.parse(dateStr);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final target = DateTime(dt.year, dt.month, dt.day);
      if (target == today) return 'Today';
      if (target == today.subtract(const Duration(days: 1))) return 'Yesterday';
      return formatDateDisplay(dateStr, dateFormat: fmt);
    } catch (_) {
      return dateStr;
    }
  }

  void _confirmDelete(BuildContext context, AppState state, TransactionModel tx) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Delete Transaction', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text(
          'Permanently delete "${tx.title}" (${formatCurrency(tx.amount, currencyCode: state.settings.currency, symbol: state.settings.currencySymbol)})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: PennyColors.rose),
            onPressed: () {
              state.deleteTransaction(tx.id);
              Navigator.pop(ctx);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _DropdownChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _DropdownChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: LiquidGlassPill(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        borderRadius: BorderRadius.circular(12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 15),
          ],
        ),
      ),
    );
  }
}
