import 'package:intl/intl.dart';

/// Formats numbers as Indian Rupees with Indian digit grouping,
/// e.g. 12840 -> ₹12,840 and 184500 -> ₹1,84,500.
class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _format = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static String format(num amount) => _format.format(amount);
}
