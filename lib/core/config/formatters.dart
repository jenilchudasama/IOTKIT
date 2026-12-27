import 'package:intl/intl.dart';

/// Indian Rupee text, e.g. ₹1,499 or ₹1,499.50.
String formatInr(num amount) {
  final whole = amount % 1 == 0;
  return NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: whole ? 0 : 2,
  ).format(amount);
}

String formatDate(DateTime date) => DateFormat('d MMM yyyy, h:mm a').format(date.toLocal());

/// Turns "Wi-Fi Module 2.4 GHz" into "wi-fi-module-2-4-ghz".
String slugify(String input) {
  final lower = input.trim().toLowerCase();
  final dashed = lower.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  return dashed.replaceAll(RegExp(r'^-+|-+$'), '');
}

/// First letter capital, the rest lower case: "perfect LETTER" becomes "Perfect letter".
/// Used for headings that admins type, so they always read the same way.
String sentenceCase(String text) {
  final t = text.trim();
  if (t.isEmpty) return t;
  return t[0].toUpperCase() + t.substring(1).toLowerCase();
}
