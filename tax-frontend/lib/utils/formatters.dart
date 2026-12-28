import 'package:intl/intl.dart';

final _inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
final _inr0 = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
final _plain = NumberFormat.decimalPattern('en_IN');

/// Indian numbering: ₹1,23,456.78
String formatInr(double value) => _inr.format(value);

/// Whole rupees: ₹1,23,457
String formatInr0(double value) => _inr0.format(value);

/// ₹ with a sign, for gains and losses: +₹1,200.00 or -₹300.00
String formatInrSigned(double value) => '${value >= 0 ? '+' : '-'}${_inr.format(value.abs())}';

/// Index levels and plain numbers with Indian grouping: 25,296.65
String formatNumber(double value, {int decimals = 2}) =>
    NumberFormat.decimalPatternDigits(locale: 'en_IN', decimalDigits: decimals).format(value);

/// Shares traded, in lakh and crore: 52.6L, 1.2Cr
String formatVolume(num value) {
  if (value >= 10000000) return '${(value / 10000000).toStringAsFixed(2)}Cr';
  if (value >= 100000) return '${(value / 100000).toStringAsFixed(1)}L';
  return _plain.format(value);
}

String formatChange(double value) {
  final sign = value >= 0 ? '+' : '';
  return '$sign${value.toStringAsFixed(2)}%';
}

String formatDate(DateTime d) => DateFormat('d MMM yyyy').format(d);

/// Bare NSE ticker from a Yahoo id: RELIANCE.NS → RELIANCE
String tickerOf(String stockId) => stockId.replaceAll(RegExp(r'\.(NS|BO)$'), '');
