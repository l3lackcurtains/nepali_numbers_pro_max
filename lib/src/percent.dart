/// Percentage formatting and Nepali percentage words.
///
/// ```dart
/// formatPercent(25)                      // '25%'
/// formatPercent(25.5, precision: 1)      // '25.5%'
/// formatPercentDevanagari(25)            // '२५%'
/// percentToNepaliWords(25)               // 'पच्चीस प्रतिशत'
/// percentToEnglishWords(25)              // 'twenty-five percent'
/// ```

library;

import 'decimal.dart';
import 'digits.dart';
import 'round.dart';
import 'types.dart';
import 'util.dart';
import 'words.dart';

/// ASCII percentage formatter.
String formatPercent(num value, {int precision = 0, String symbol = '%'}) {
  ensureFiniteNumber(value, 'formatPercent');
  return '${jsNumToString(roundPaisa(value, RoundingMode.halfUp, precision))}$symbol';
}

/// Devanagari percentage formatter (digits in Devanagari, ASCII `%`).
String formatPercentDevanagari(
  num value, {
  int precision = 0,
  String symbol = '%',
}) => toDevanagariDigits(
  formatPercent(value, precision: precision, symbol: symbol),
);

/// Split a percentage value into its integer part and its decimal digits.
/// Uses the decimal representation of the number, so values in exponent
/// notation (`1e-7`) are handled as well.
({num intPart, String decimals}) _splitPercent(num value) {
  final parts = toDecimalParts(value);
  final magnitude = double.parse(parts.intPart);
  return (
    intPart: parts.negative ? -magnitude : magnitude,
    decimals: parts.fracPart,
  );
}

/// Nepali words for a percentage value.
String percentToNepaliWords(num value) {
  ensureFiniteNumber(value, 'percentToNepaliWords');
  if (value != value.roundToDouble()) {
    // Nepali commonly says e.g. "पच्चीस दशमलव पाँच प्रतिशत".
    final split = _splitPercent(value);
    var out = '${toNepaliWords(split.intPart)} दशमलव';
    for (var i = 0; i < split.decimals.length; i++) {
      out += ' ${toNepaliWords(int.parse(split.decimals[i]))}';
    }
    return '$out प्रतिशत';
  }
  return '${toNepaliWords(value)} प्रतिशत';
}

/// English (Indian-system) words for a percentage value.
String percentToEnglishWords(num value) {
  ensureFiniteNumber(value, 'percentToEnglishWords');
  if (value != value.roundToDouble()) {
    final split = _splitPercent(value);
    var out = '${toEnglishWordsNepaliSystem(split.intPart)} point';
    for (var i = 0; i < split.decimals.length; i++) {
      out += ' ${toEnglishWordsNepaliSystem(int.parse(split.decimals[i]))}';
    }
    return '$out percent';
  }
  return '${toEnglishWordsNepaliSystem(value)} percent';
}
