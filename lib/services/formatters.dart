import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';

String formatCurrency(
  double amount, {
  String currencyCode = 'INR',
  String symbol = '₹',
  bool signed = false,
}) {
  final absVal = amount.abs();
  final locale = currencyCode == 'INR' ? 'en_IN' : 'en_US';
  final formatter = NumberFormat('#,##,##0.##', locale);
  if (currencyCode != 'INR') {
    final standard = NumberFormat('#,##0.##', 'en_US');
    final body = standard.format(absVal);
    if (signed) {
      return '${amount < 0 ? '-' : '+'}$symbol$body';
    }
    return '${amount < 0 ? '-' : ''}$symbol$body';
  }
  final body = formatter.format(absVal);
  if (signed) {
    return '${amount < 0 ? '-' : '+'}$symbol$body';
  }
  return '${amount < 0 ? '-' : ''}$symbol$body';
}

String formatCompactCurrency(double val, String symbol) {
  final abs = val.abs();
  final sign = val < 0 ? '-' : '';
  if (abs >= 100000) return '$sign$symbol${(abs / 100000).toStringAsFixed(1)}L';
  if (abs >= 1000) return '$sign$symbol${(abs / 1000).toStringAsFixed(0)}k';
  return '$sign$symbol${abs.toStringAsFixed(0)}';
}

String formatDateDisplay(String isoDate, {String dateFormat = 'dd/MM/yyyy'}) {
  try {
    final parsed = DateTime.parse(isoDate);
    switch (dateFormat) {
      case 'MM/dd/yyyy':
        return DateFormat('MM/dd/yyyy').format(parsed);
      case 'yyyy-MM-dd':
        return DateFormat('yyyy-MM-dd').format(parsed);
      case 'dd/MM/yyyy':
      default:
        return DateFormat('dd/MM/yyyy').format(parsed);
    }
  } catch (_) {
    return isoDate;
  }
}

Color parseColorHex(String hex) {
  final cleaned = hex.replaceFirst('#', '').trim();
  if (cleaned.length == 6) {
    return Color(int.parse('FF$cleaned', radix: 16));
  }
  if (cleaned.length == 8) {
    return Color(int.parse(cleaned, radix: 16));
  }
  return const Color(0xFF10B981);
}

String _sanitizeCsvField(Object? value) {
  if (value == null) return '""';
  var str = value.toString();
  if (RegExp(r'^[=+\-@\t\r]').hasMatch(str)) {
    str = "'$str";
  }
  final escaped = str.replaceAll('"', '""');
  return '"$escaped"';
}

String buildSanitizedCsv(
  List<TransactionModel> transactions,
  List<CategoryModel> categories,
) {
  final catMap = {for (final c in categories) c.id: c.name};
  final headers = [
    'Transaction ID',
    'Transaction Title',
    'Transaction Type',
    'Amount',
    'Category',
    'Date',
    'Payment Method',
    'Description',
  ];

  final lines = <String>[headers.join(',')];
  for (final t in transactions) {
    final catName = catMap[t.categoryId] ?? 'Uncategorized';
    final pmLabel = t.paymentMethod.wireValue.replaceAll('_', ' ').toUpperCase();
    lines.add([
      _sanitizeCsvField(t.id),
      _sanitizeCsvField(t.title),
      _sanitizeCsvField(t.type.name.toUpperCase()),
      _sanitizeCsvField(t.amount),
      _sanitizeCsvField(catName),
      _sanitizeCsvField(t.date),
      _sanitizeCsvField(pmLabel),
      _sanitizeCsvField(t.notes ?? ''),
    ].join(','));
  }
  return '\uFEFF${lines.join('\r\n')}';
}
