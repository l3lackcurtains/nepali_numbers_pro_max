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

/// Greatest common divisor of two non-negative integers.
int _gcd(int a, int b) {
  var x = a;
  var y = b;
  while (y != 0) {
    final t = y;
    y = x % y;
    x = t;
  }
  return x;
}

/// Reduce `num/den` to its lowest terms. `2/4` and `1/2` are the same
/// fraction and must produce the same words.
({int num, int den}) _reduceFraction(int num, int den) {
  if (num == 0) return (num: num, den: den);
  final divisor = _gcd(num, den);
  return divisor == 1
      ? (num: num, den: den)
      : (num: num ~/ divisor, den: den ~/ divisor);
}

/// Convert a fraction `num/den` to Nepali words.
/// Common forms (1/2 = आधा, 1/4 = एक चौथाइ, 3/4 = तीन चौथाइ, 1/3, 2/3) use
/// curated words; everything else falls back to `"<num> भाग <den>"`.
///
/// The fraction is reduced first, so `2/4` is spelled like `1/2`.
String fractionToNepaliWords(num num, num den) {
  ensureFiniteNumber(num, 'fractionToNepaliWords');
  ensureFiniteNumber(den, 'fractionToNepaliWords');
  if (num != num.roundToDouble() || den != den.roundToDouble()) {
    throw ArgumentError('fractionToNepaliWords: integers required');
  }
  if (den == 0) {
    throw RangeError('fractionToNepaliWords: denominator is zero');
  }

  final negative = (num < 0) != (den < 0);
  final reduced = _reduceFraction(num.abs().toInt(), den.abs().toInt());
  final a = reduced.num;
  final b = reduced.den;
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
///
/// The fraction is reduced first, so `4/8` is spelled like `1/2`.
String fractionToEnglishWords(num num, num den) {
  ensureFiniteNumber(num, 'fractionToEnglishWords');
  ensureFiniteNumber(den, 'fractionToEnglishWords');
  if (num != num.roundToDouble() || den != den.roundToDouble()) {
    throw ArgumentError('fractionToEnglishWords: integers required');
  }
  if (den == 0) {
    throw RangeError('fractionToEnglishWords: denominator is zero');
  }
  final negative = (num < 0) != (den < 0);
  final reduced = _reduceFraction(num.abs().toInt(), den.abs().toInt());
  final a = reduced.num;
  final b = reduced.den;
  const common = <String, String>{
    '1/2': 'half',
    '1/3': 'one third',
    '2/3': 'two thirds',
    '1/4': 'one quarter',
    '3/4': 'three quarters',
  };
  final body =
      common['$a/$b'] ??
      '${toEnglishWordsNepaliSystem(a)} over ${toEnglishWordsNepaliSystem(b)}';
  return negative ? '$kNegativeEn $body' : body;
}

/// Convert a decimal value to its closest common Nepali fraction word, if any
/// matches within tolerance; otherwise returns `null`.
///
/// Negative values keep their sign: `-0.5` → `'ऋणात्मक आधा'`.
///
/// ```dart
/// decimalToNepaliFraction(0.5)   // 'आधा'
/// decimalToNepaliFraction(0.75)  // 'तीन चौथाइ'
/// decimalToNepaliFraction(0.42)  // null
/// decimalToNepaliFraction(-0.5)  // 'ऋणात्मक आधा'
/// ```
String? decimalToNepaliFraction(num value, [double tolerance = 0.001]) {
  ensureFiniteNumber(value, 'decimalToNepaliFraction');
  final magnitude = value.abs();
  for (final f in kNepaliFractionsTable) {
    if ((magnitude - f.num / f.den).abs() <= tolerance) {
      return value < 0 ? '$kNegativeNe ${f.word}' : f.word;
    }
  }
  return null;
}
