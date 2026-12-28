import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../constants/default_data.dart';
import '../models/models.dart';
import '../services/formatters.dart';
import '../state/app_state.dart';
import '../theme/liquid_glass.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  TransactionType _tab = TransactionType.expense;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sym = state.settings.currencySymbol;
    final code = state.settings.currency;

    final stats = <String, ({double total, int count})>{};
    for (final t in state.transactions) {
      final prev = stats[t.categoryId] ?? (total: 0.0, count: 0);
      stats[t.categoryId] = (total: prev.total + t.amount, count: prev.count + 1);
    }

    final expenseCount =
        state.categories.where((c) => c.type == TransactionType.expense).length;
    final incomeCount =
        state.categories.where((c) => c.type == TransactionType.income).length;
    final filtered = state.categories.where((c) => c.type == _tab).toList();

    return ListView(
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
                    'Categories & Tags',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : PennyColors.lightText,
                    ),
                  ),
                  const Text(
                    'Customize colors, icons, and classifications',
                    style: TextStyle(fontSize: 11.5, color: PennyColors.slateMuted),
                  ),
                ],
              ),
            ),
            BouncyTapWrapper(
              onTap: () => _openCategoryModal(context, null),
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
                      'New Category',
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
        const SizedBox(height: 14),

        // Expense / Income Switcher
        LiquidGlassPill(
          padding: const EdgeInsets.all(4),
          borderRadius: BorderRadius.circular(16),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _tab = TransactionType.expense),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: _tab == TransactionType.expense
                          ? (isDark ? const Color(0xFF1E293B) : Colors.white)
                          : Colors.transparent,
                    ),
                    child: Center(
                      child: Text(
                        'Expenses ($expenseCount)',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: _tab == TransactionType.expense
                              ? PennyColors.rose
                              : PennyColors.slateMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _tab = TransactionType.income),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: _tab == TransactionType.income
                          ? (isDark ? const Color(0xFF1E293B) : Colors.white)
                          : Colors.transparent,
                    ),
                    child: Center(
                      child: Text(
                        'Income ($incomeCount)',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: _tab == TransactionType.income
                              ? PennyColors.emerald
                              : PennyColors.slateMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        ...filtered.map((cat) {
          final st = stats[cat.id] ?? (total: 0.0, count: 0);
          final col = parseColorHex(cat.colorHex);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: LiquidGlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: col,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(iconDataForName(cat.icon),
                        color: Colors.white, size: 20),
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
                                cat.name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (cat.isDefault) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : Colors.black.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'DEFAULT',
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    color: PennyColors.slateMuted,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${formatCurrency(st.total, currencyCode: code, symbol: sym)} • ${st.count} tx',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: PennyColors.slateMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _openCategoryModal(context, cat),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                  ),
                  IconButton(
                    onPressed: () => _confirmDeleteCategory(context, state, cat),
                    icon: const Icon(Icons.delete_outline_rounded,
                        size: 18, color: PennyColors.rose),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  void _openCategoryModal(BuildContext context, CategoryModel? cat) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CategoryFormSheet(editingCategory: cat),
    );
  }

  void _confirmDeleteCategory(
      BuildContext context, AppState state, CategoryModel cat) {
    final inUse = state.isCategoryInUse(cat.id);
    final alternatives = state.categories
        .where((c) => c.type == cat.type && c.id != cat.id)
        .toList();

    if (inUse && alternatives.isEmpty) {
      state.onToast?.call(
        'Cannot delete the last remaining category with transactions.',
        isError: true,
      );
      return;
    }

    String? selectedReassign = alternatives.isNotEmpty ? alternatives.first.id : null;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text('Delete "${cat.name}"?',
              style: const TextStyle(fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                inUse
                    ? 'Existing transactions use this category. Select a replacement category to move them to:'
                    : 'Permanently delete this category?',
                style: const TextStyle(fontSize: 13),
              ),
              if (inUse) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: selectedReassign,
                  items: alternatives
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDlgState(() => selectedReassign = v),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: PennyColors.rose),
              onPressed: () {
                state.deleteCategory(cat.id, reassignToId: selectedReassign);
                Navigator.pop(ctx);
              },
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryFormSheet extends StatefulWidget {
  final CategoryModel? editingCategory;
  const _CategoryFormSheet({this.editingCategory});

  @override
  State<_CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends State<_CategoryFormSheet> {
  final _nameCtrl = TextEditingController();
  late TransactionType _type;
  late String _icon;
  late String _colorHex;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.editingCategory;
    if (e != null) {
      _nameCtrl.text = e.name;
      _type = e.type;
      _icon = e.icon;
      _colorHex = e.colorHex;
    } else {
      _type = TransactionType.expense;
      _icon = 'Tag';
      _colorHex = '#10b981';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter a category name.');
      return;
    }
    final state = context.read<AppState>();
    if (widget.editingCategory != null) {
      state.updateCategory(
        widget.editingCategory!.copyWith(
          name: name,
          type: _type,
          icon: _icon,
          colorHex: _colorHex,
        ),
      );
    } else {
      state.addCategory(
        name: name,
        type: _type,
        icon: _icon,
        colorHex: _colorHex,
      );
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final activeCol = parseColorHex(_colorHex);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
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
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: activeCol,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(iconDataForName(_icon),
                                  color: Colors.white, size: 18),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                widget.editingCategory != null
                                    ? 'Edit Category'
                                    : 'New Category',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Expense'),
                          selected: _type == TransactionType.expense,
                          selectedColor: PennyColors.rose.withValues(alpha: 0.2),
                          onSelected: (_) =>
                              setState(() => _type = TransactionType.expense),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Income'),
                          selected: _type == TransactionType.income,
                          selectedColor:
                              PennyColors.emerald.withValues(alpha: 0.2),
                          onSelected: (_) =>
                              setState(() => _type = TransactionType.income),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameCtrl,
                    decoration: liquidInputDecoration(
                      context,
                      hint: 'e.g. Pet Care, Gym',
                    ).copyWith(labelText: 'Category Name'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 6),
                    Text(_error!,
                        style: const TextStyle(
                            color: PennyColors.rose, fontSize: 12)),
                  ],
                  const SizedBox(height: 14),
                  const Text('Theme Color',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: availableCategoryColors.map((hex) {
                      final selected = hex == _colorHex;
                      return GestureDetector(
                        onTap: () => setState(() => _colorHex = hex),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: parseColorHex(hex),
                          ),
                          child: selected
                              ? const Icon(Icons.check_rounded,
                                  color: Colors.white, size: 16)
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text('Select Icon',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 140,
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 6,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                      ),
                      itemCount: availableCategoryIcons.length,
                      itemBuilder: (context, idx) {
                        final ic = availableCategoryIcons[idx];
                        final selected = ic == _icon;
                        return GestureDetector(
                          onTap: () => setState(() => _icon = ic),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: selected
                                  ? PennyColors.emeraldDark
                                  : Colors.grey.withValues(alpha: 0.12),
                            ),
                            child: Icon(
                              iconDataForName(ic),
                              size: 18,
                              color: selected ? Colors.white : null,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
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
                        'Save Category',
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
      ),
    );
  }
}
