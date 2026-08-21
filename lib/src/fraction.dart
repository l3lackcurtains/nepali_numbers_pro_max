/// Fractions and common Nepali fraction words.
///
/// ```dart
/// fractionToNepaliWords(1, 2)  // 'आधा'
/// fractionToNepaliWords(3, 4)  // 'तीन चौथाइ'
/// fractionToNepaliWords(7, 9)  // 'सात भाग नौ' (no special form, falls back)
/// ```

library;

import 'constants.dart';
import 'util.dart';
import 'words.dart';

/// Convert a fraction `num/den` to Nepali words.
/// Common forms (1/2 = आधा, 1/4 = एक चौथाइ, 3/4 = तीन चौथाइ, 1/3, 2/3) use
/// curated words; everything else falls back to `"<num> भाग <den>"`.
String fractionToNepaliWords(num num, num den) {
  ensureFiniteNumber(num, 'fractionToNepaliWords');
  ensureFiniteNumber(den, 'fractionToNepaliWords');
  if (num != num.truncate() || den != den.truncate()) {
    throw ArgumentError('fractionToNepaliWords: integers required');
  }
  if (den == 0) {
    throw RangeError('fractionToNepaliWords: denominator is zero');
  }

  final negative = (num < 0) != (den < 0);
  final a = num.abs().toInt();
  final b = den.abs().toInt();
  String? match;
  for (final f in kNepaliFractionsTable) {
    if (f.num == a && f.den == b) {
      match = f.word;
      break;
    }
  }
  final body = match ?? '${toNepaliWords(a)} भाग ${toNepaliWords(b)}';
  return negative ? '$kNegativeNe $body' : body;
}

/// Convert a fraction to English words ("three quarters", "two thirds", …)
/// with Indian-system fallback for unusual fractions.
String fractionToEnglishWords(num num, num den) {
  ensureFiniteNumber(num, 'fractionToEnglishWords');
  ensureFiniteNumber(den, 'fractionToEnglishWords');
  if (num != num.truncate() || den != den.truncate()) {
    throw ArgumentError('fractionToEnglishWords: integers required');
  }
  if (den == 0) {
    throw RangeError('fractionToEnglishWords: denominator is zero');
  }
  final negative = (num < 0) != (den < 0);
  final a = num.abs().toInt();
  final b = den.abs().toInt();
  const common = <String, String>{
    '1/2': 'half',
    '1/3': 'one third',
    '2/3': 'two thirds',
    '1/4': 'one quarter',
    '3/4': 'three quarters',
  };
  final body =
      common['$a/$b'] ?? '${toEnglishWordsNepaliSystem(a)} over ${toEnglishWordsNepaliSystem(b)}';
  return negative ? '$kNegativeEn $body' : body;
}

/// Convert a decimal value to its closest common Nepali fraction word, if any
/// matches within tolerance; otherwise returns `null`.
///
/// ```dart
/// decimalToNepaliFraction(0.5)   // 'आधा'
/// decimalToNepaliFraction(0.75)  // 'तीन चौथाइ'
/// decimalToNepaliFraction(0.42)  // null
/// ```
String? decimalToNepaliFraction(num value, [double tolerance = 0.001]) {
  ensureFiniteNumber(value, 'decimalToNepaliFraction');
  for (final f in kNepaliFractionsTable) {
    if ((value - f.num / f.den).abs() <= tolerance) return f.word;
  }
  return null;
}
