/// NPR currency formatting.
///
/// Five canonical symbols are supported:
///   `Rs.`  (most common, English contexts)
///   `रु.`  (most common, Nepali contexts)
///   `रू`   (alternate Devanagari)
///   `₨`    (Unicode rupee sign U+20A8)
///   `NPR`  (ISO-4217 currency code)
///
/// Formatting always uses Indian-style 3-2-2 grouping. Decimals default to 2
/// (paisa) but can be 0 (whole rupees) or any other precision.
///
/// ```dart
/// formatNPR(1234567.89)            // 'Rs. 12,34,567.89'
/// formatNPRDevanagari(1234567.89)  // 'रु. १२,३४,५६७.८९'
/// formatNPRAccounting(-500)        // '(Rs. 500.00)'
/// ```

library;

import 'digits.dart';
import 'grouping.dart';
import 'round.dart';
import 'types.dart';
import 'util.dart';

/// Standard ASCII NPR formatter. Most invoices and emails want this.
///
/// ```dart
/// formatNPR(1234567.89)                // 'Rs. 12,34,567.89'
/// formatNPR(1234567.89, symbol: 'NPR') // 'NPR 12,34,567.89'
/// formatNPR(1234567.89, precision: 0)  // 'Rs. 12,34,568'
/// ```
String formatNPR(
  num amount, {
  String symbol = 'Rs.',
  int precision = 2,
  RoundingMode rounding = RoundingMode.halfUp,
  NprSymbolPosition symbolPosition = NprSymbolPosition.prefix,
  String symbolSpacing = ' ',
  bool devanagari = false,
  String? separator,
  String? decimal,
}) {
  ensureFiniteNumber(amount, 'formatNPR');
  final rounded = roundPaisa(amount, rounding, precision).toDouble();
  final negative = rounded.isNegative && rounded != 0;
  final fixedStr = rounded.abs().toStringAsFixed(precision);
  final grouped = groupNepali(fixedStr, separator: separator ?? ',', decimal: decimal ?? '.');
  final digits = devanagari ? toDevanagariDigits(grouped) : grouped;
  final body = symbolPosition == NprSymbolPosition.prefix
      ? '$symbol$symbolSpacing$digits'
      : '$digits$symbolSpacing$symbol';
  return negative ? '-$body' : body;
}

/// Convenience: format with Devanagari digits and the `रु.` symbol.
///
/// ```dart
/// formatNPRDevanagari(1234567.89)  // 'रु. १२,३४,५६७.८९'
/// ```
String formatNPRDevanagari(
  num amount, {
  String symbol = 'रु.',
  int precision = 2,
  RoundingMode rounding = RoundingMode.halfUp,
  NprSymbolPosition symbolPosition = NprSymbolPosition.prefix,
  String symbolSpacing = ' ',
  String? separator,
  String? decimal,
}) =>
    formatNPR(
      amount,
      symbol: symbol,
      precision: precision,
      rounding: rounding,
      symbolPosition: symbolPosition,
      symbolSpacing: symbolSpacing,
      devanagari: true,
      separator: separator,
      decimal: decimal,
    );

/// Accounting style — negatives wrapped in parentheses (no minus sign), as on
/// balance sheets.
///
/// ```dart
/// formatNPRAccounting(-500)  // '(Rs. 500.00)'
/// formatNPRAccounting(500)   // 'Rs. 500.00'
/// ```
String formatNPRAccounting(num amount, {String symbol = 'Rs.', int precision = 2, RoundingMode rounding = RoundingMode.halfUp, NprSymbolPosition symbolPosition = NprSymbolPosition.prefix, String symbolSpacing = ' ', String? separator, String? decimal}) {
  if (amount < 0) {
    return '(${formatNPR(amount.abs(), symbol: symbol, precision: precision, rounding: rounding, symbolPosition: symbolPosition, symbolSpacing: symbolSpacing, separator: separator, decimal: decimal)})';
  }
  return formatNPR(amount,
      symbol: symbol,
      precision: precision,
      rounding: rounding,
      symbolPosition: symbolPosition,
      symbolSpacing: symbolSpacing,
      separator: separator,
      decimal: decimal);
}

/// Compact NPR formatting — `Rs. 1.5L`, `Rs. 25Cr`, etc. See
/// `formatCompactNepali` for fully Nepali output; this is the English/short
/// variant with an NPR prefix.
///
/// ```dart
/// formatNPRCompact(150000)      // 'Rs. 1.5L'
/// formatNPRCompact(2500000000)  // 'Rs. 25Cr'
/// ```
String formatNPRCompact(
  num amount, {
  String symbol = 'Rs.',
  String symbolSpacing = ' ',
  int precision = 1,
}) {
  ensureFiniteNumber(amount, 'formatNPRCompact');
  final sign = amount < 0 ? '-' : '';
  final abs = amount.abs();
  const scalesEn = <(double, String)>[
    (1e19, 'MS'), // mahashankh
    (1e17, 'S'), // shankh
    (1e15, 'P'), // padma
    (1e13, 'N'), // neel
    (1e11, 'Kh'), // kharab
    (1e9, 'Ar'), // arab
    (1e7, 'Cr'), // crore
    (1e5, 'L'), // lakh
    (1e3, 'K'), // thousand
  ];
  for (final (base, suffix) in scalesEn) {
    if (abs >= base) {
      final v = roundPaisa(abs / base, RoundingMode.halfUp, precision);
      return '$sign$symbol$symbolSpacing${jsNumToString(v)}$suffix';
    }
  }
  return '$sign$symbol$symbolSpacing'
      '${jsNumToString(roundPaisa(abs, RoundingMode.halfUp, precision))}';
}

final RegExp _rsSymbolRE = RegExp('Rs\\.?', caseSensitive: false);
final RegExp _devSymbolRE = RegExp('रु\\.?|रू\\.?');
final RegExp _codeSymbolRE = RegExp('₨|NPR', caseSensitive: false);

/// Strip an NPR-style symbol (any of the supported presets) from a string.
String stripNprSymbol(String s) => s
    .replaceAll(_rsSymbolRE, '')
    .replaceAll(_devSymbolRE, '')
    .replaceAll(_codeSymbolRE, '')
    .trim();
