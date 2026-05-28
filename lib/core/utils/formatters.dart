import 'package:intl/intl.dart';

final _currency = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);

final _number = NumberFormat.decimalPattern('en_IN');

String money(num value) => _currency.format(value);

String sqft(num value) => '${_number.format(value)} sq.ft';

String cleanNumber(num value) {
  if (value == value.truncateToDouble()) return value.toStringAsFixed(0);
  return value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

String feet(num value) =>
    '${value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1)} ft';

String phoneOrDash(String value) => value.trim().isEmpty ? '-' : value.trim();
