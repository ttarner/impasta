import 'package:intl/intl.dart';

/// 2.4 → "2,4" in Italian, "2.4" in English. No trailing zeros.
String formatNumber(num value, String locale) {
  final format = NumberFormat.decimalPattern(locale)
    ..minimumFractionDigits = 0
    ..maximumFractionDigits = 2;
  return format.format(value);
}

/// Accepts both "28,5" and "28.5". Null unless it is a number above zero,
/// or zero itself when [allowZero] is set.
double? parseNumber(String text, {bool allowZero = false}) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  if (value == null || !value.isFinite || value < 0) return null;
  if (value == 0 && !allowZero) return null;
  return value;
}
