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

import 'decimal.dart';
import 'digits.dart';
import 'grouping.dart';
import 'round.dart';
import 'types.dart';
import 'util.dart';

/// Standard ASCII NPR formatter. Most invoices and emails want this.
///
/// The amount is rounded **decimal-exactly** (see [roundPaisa]) and rendered
/// from the rounded digits, so `1.005` formats as `Rs. 1.01` and huge
/// amounts never fall back to exponent notation.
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
  if (precision < 0) {
    throw RangeError(
      'formatNPR: precision must be a non-negative integer, got $precision',
    );
  }
  final parts = roundDecimalParts(toDecimalParts(amount), precision, rounding);
  final fixedStr = formatDecimalParts(
    DecimalParts(
      negative: false,
      intPart: parts.intPart,
      fracPart: parts.fracPart,
    ),
    precision,
  );
  final grouped = groupNepali(
    fixedStr,
    separator: separator ?? ',',
    decimal: decimal ?? '.',
  );
  final digits = devanagari ? toDevanagariDigits(grouped) : grouped;
  final body = symbolPosition == NprSymbolPosition.prefix
      ? '$symbol$symbolSpacing$digits'
      : '$digits$symbolSpacing$symbol';
  return parts.negative ? '-$body' : body;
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
}) => formatNPR(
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
String formatNPRAccounting(
  num amount, {
  String symbol = 'Rs.',
  int precision = 2,
  RoundingMode rounding = RoundingMode.halfUp,
  NprSymbolPosition symbolPosition = NprSymbolPosition.prefix,
  String symbolSpacing = ' ',
  String? separator,
  String? decimal,
}) {
  if (amount < 0) {
    return '(${formatNPR(amount.abs(), symbol: symbol, precision: precision, rounding: rounding, symbolPosition: symbolPosition, symbolSpacing: symbolSpacing, separator: separator, decimal: decimal)})';
  }
  return formatNPR(
    amount,
    symbol: symbol,
    precision: precision,
    rounding: rounding,
    symbolPosition: symbolPosition,
    symbolSpacing: symbolSpacing,
    separator: separator,
    decimal: decimal,
  );
}

/// Compact NPR formatting — `Rs. 1.5L`, `Rs. 25Cr`, etc. See
/// [formatCompactNepali] for fully Nepali output; this is the English/short
/// variant with an NPR prefix.
///
/// The [devanagari] flag renders the digits in Devanagari script and
/// [symbolPosition] places the symbol before or after the amount.
///
/// ```dart
/// formatNPRCompact(150000)      // 'Rs. 1.5L'
/// formatNPRCompact(2500000000)  // 'Rs. 2.5Ar'
/// formatNPRCompact(150000, symbolPosition: NprSymbolPosition.suffix) // '1.5L Rs.'
/// formatNPRCompact(150000, devanagari: true)                      // 'Rs. १.५L'
/// ```
String formatNPRCompact(
  num amount, {
  String symbol = 'Rs.',
  String symbolSpacing = ' ',
  NprSymbolPosition symbolPosition = NprSymbolPosition.prefix,
  bool devanagari = false,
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
  String? body;
  for (final (base, suffix) in scalesEn) {
    if (abs >= base) {
      final v = roundPaisa(abs / base, RoundingMode.halfUp, precision);
      body = '${jsNumToString(v)}$suffix';
      break;
    }
  }
  final text =
      body ?? jsNumToString(roundPaisa(abs, RoundingMode.halfUp, precision));
  final digits = devanagari ? toDevanagariDigits(text) : text;
  final withSymbol = symbolPosition == NprSymbolPosition.prefix
      ? '$symbol$symbolSpacing$digits'
      : '$digits$symbolSpacing$symbol';
  return '$sign$withSymbol';
}

/// Standalone `Rs` / `Rs.` — not a letter before or after it.
final RegExp _rsSymbolRE = RegExp(
  r'(?<![A-Za-z])Rs\.?(?![A-Za-z])',
  caseSensitive: false,
);

/// Standalone `रु` / `रु.` — not followed by a Devanagari letter.
final RegExp _neSymbolRE = RegExp('रु\\.?(?![\\u0900-\\u0965\\u0970-\\u097F])');

/// Standalone `रू` / `रू.` — not followed by a Devanagari letter.
final RegExp _neAltSymbolRE = RegExp(
  'रू\\.?(?![\\u0900-\\u0965\\u0970-\\u097F])',
);

/// The Unicode rupee sign — always removed.
final RegExp _rupeeSignRE = RegExp('₨');

/// Standalone `NPR` — not a letter before or after it.
final RegExp _codeSymbolRE = RegExp(
  r'(?<![A-Za-z])NPR(?![A-Za-z])',
  caseSensitive: false,
);

/// Strip an NPR-style symbol (any of the supported presets) from a string.
///
/// Only **standalone** symbols are removed — text that merely contains the
/// same letters is left untouched.
///
/// ```dart
/// stripNprSymbol('Rs. 100')   // '100'
/// stripNprSymbol('Bars')       // 'Bars'
/// stripNprSymbol('first')      // 'first'
/// stripNprSymbol('रुपैयाँ 100')  // 'रुपैयाँ 100'
/// ```
String stripNprSymbol(String s) => s
    .replaceAll(_rsSymbolRE, '')
    .replaceAll(_neSymbolRE, '')
    .replaceAll(_neAltSymbolRE, '')
    .replaceAll(_rupeeSignRE, '')
    .replaceAll(_codeSymbolRE, '')
    .trim();
