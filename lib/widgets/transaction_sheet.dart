import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../constants/default_data.dart';
import '../models/models.dart';
import '../services/formatters.dart';
import '../state/app_state.dart';
import '../theme/liquid_glass.dart';

class TransactionSheet extends StatefulWidget {
  final TransactionModel? editingTransaction;
  const TransactionSheet({super.key, this.editingTransaction});

  @override
  State<TransactionSheet> createState() => _TransactionSheetState();
}

class _TransactionSheetState extends State<TransactionSheet> {
  late TransactionType _type;
  late String _categoryId;
  late DateTime _date;
  late PaymentMethod _paymentMethod;
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final editing = widget.editingTransaction;
    if (editing != null) {
      _type = editing.type;
      _categoryId = editing.categoryId;
      _date = DateTime.tryParse(editing.date) ?? DateTime.now();
      _paymentMethod = editing.paymentMethod;
      _titleCtrl.text = editing.title;
      _amountCtrl.text = editing.amount.toStringAsFixed(
        editing.amount.truncateToDouble() == editing.amount ? 0 : 2,
      );
      _notesCtrl.text = editing.notes ?? '';
    } else {
      _type = TransactionType.expense;
      final cats = state.categories.where((c) => c.type == _type).toList();
      _categoryId = cats.isNotEmpty ? cats.first.id : 'cat-food';
      _date = DateTime.now();
      _paymentMethod = PaymentMethod.upi;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _changeType(TransactionType next) {
    if (_type == next) return;
    HapticFeedback.selectionClick();
    final state = context.read<AppState>();
    final valid = state.categories.where((c) => c.type == next).toList();
    setState(() {
      _type = next;
      if (!valid.any((c) => c.id == _categoryId) && valid.isNotEmpty) {
        _categoryId = valid.first.id;
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    final amt = double.tryParse(_amountCtrl.text.trim());
    if (title.isEmpty) {
      setState(() => _error = 'Please enter a transaction title.');
      return;
    }
    if (amt == null || amt <= 0) {
      setState(() => _error = 'Please enter a valid positive amount.');
      return;
    }

    final isoDate = '${_date.year.toString().padLeft(4, '0')}-'
        '${_date.month.toString().padLeft(2, '0')}-'
        '${_date.day.toString().padLeft(2, '0')}';

    final state = context.read<AppState>();
    if (widget.editingTransaction != null) {
      state.updateTransaction(
        widget.editingTransaction!.copyWith(
          title: title,
          amount: amt,
          type: _type,
          categoryId: _categoryId,
          date: isoDate,
          paymentMethod: _paymentMethod,
          notes: _notesCtrl.text.trim(),
          clearNotes: _notesCtrl.text.trim().isEmpty,
        ),
      );
    } else {
      state.addTransaction(
        title: title,
        amount: amt,
        type: _type,
        categoryId: _categoryId,
        date: isoDate,
        paymentMethod: _paymentMethod,
        notes: _notesCtrl.text.trim(),
      );
    }
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final relevantCats = state.categories.where((c) => c.type == _type).toList();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 24, 12, 12),
          child: LiquidGlassCard(
            enableBlur: true,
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
                        widget.editingTransaction != null
                            ? 'Edit Transaction'
                            : 'New Transaction',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : PennyColors.lightText,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Sliding Gradient Capsule Expense / Income Toggle
                  LiquidGlassPill(
                    padding: const EdgeInsets.all(4),
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      children: [
                        AnimatedAlign(
                          alignment: _type == TransactionType.expense
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          duration: const Duration(milliseconds: 320),
                          curve: kPennySpringCurve,
                          child: FractionallySizedBox(
                            widthFactor: 0.5,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 280),
                              height: 38,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: _type == TransactionType.expense
                                    ? PennyColors.rose
                                    : PennyColors.emeraldDark,
                                boxShadow: [
                                  BoxShadow(
                                    color: (_type == TransactionType.expense
                                            ? PennyColors.rose
                                            : PennyColors.emeraldDark)
                                        .withValues(alpha: 0.28),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _changeType(TransactionType.expense),
                                child: SizedBox(
                                  height: 38,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.south_west_rounded,
                                        size: 16,
                                        color: _type == TransactionType.expense
                                            ? Colors.white
                                            : PennyColors.slateMuted,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Expense',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: _type == TransactionType.expense
                                              ? Colors.white
                                              : PennyColors.slateMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _changeType(TransactionType.income),
                                child: SizedBox(
                                  height: 38,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.north_east_rounded,
                                        size: 16,
                                        color: _type == TransactionType.income
                                            ? Colors.white
                                            : PennyColors.slateMuted,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Income',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: _type == TransactionType.income
                                              ? Colors.white
                                              : PennyColors.slateMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: PennyColors.rose,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),
                  TextField(
                    controller: _titleCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: liquidInputDecoration(
                      context,
                      hint: 'e.g. Organic Groceries, Salary',
                    ).copyWith(labelText: 'Title'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _amountCtrl,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          decoration: liquidInputDecoration(
                            context,
                            hint: '0',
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
                          ).copyWith(labelText: 'Amount'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: GestureDetector(
                          onTap: _pickDate,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: isDark
                                  ? const Color(0xFF0F172A).withValues(alpha: 0.68)
                                  : const Color(0xFFF1F5F9).withValues(alpha: 0.85),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : const Color(0xFFCBD5E1),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    formatDateDisplay(
                                      '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
                                      dateFormat: state.settings.dateFormat,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Icon(Icons.calendar_today_rounded,
                                    size: 14, color: PennyColors.emerald),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),
                  const Text(
                    'Category',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: relevantCats.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final c = relevantCats[idx];
                        final selected = c.id == _categoryId;
                        final col = parseColorHex(c.colorHex);
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _categoryId = c.id);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            curve: kPennySpringCurve,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: selected
                                  ? col
                                  : col.withValues(alpha: isDark ? 0.18 : 0.12),
                              border: Border.all(
                                color: selected ? col : col.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  iconDataForName(c.icon),
                                  size: 15,
                                  color: selected ? Colors.white : col,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  c.name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? Colors.white
                                        : (isDark ? Colors.white : PennyColors.lightText),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 14),
                  const Text(
                    'Payment Method',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: PaymentMethod.values.map((pm) {
                      final selected = pm == _paymentMethod;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _paymentMethod = pm);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          curve: kPennySpringCurve,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 7),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: selected
                                ? PennyColors.emeraldDark
                                : (isDark
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : Colors.black.withValues(alpha: 0.05)),
                          ),
                          child: Text(
                            pm.label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : (isDark ? Colors.white70 : Colors.black87),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 14),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    maxLength: 300,
                    decoration: liquidInputDecoration(
                      context,
                      hint: 'Optional notes or receipt memo...',
                    ).copyWith(labelText: 'Notes (Optional)', counterText: ''),
                  ),

                  const SizedBox(height: 16),
                  BouncyTapWrapper(
                    onTap: _submit,
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                          colors: [PennyColors.emeraldDark, PennyColors.teal],
                        ),
                      ),
                      child: Text(
                        widget.editingTransaction != null
                            ? 'Save Changes'
                            : 'Save Transaction',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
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
