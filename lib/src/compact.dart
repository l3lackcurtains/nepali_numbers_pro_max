/// Compact / abbreviated number formatting using Nepali (Indian) scales.
///
/// ```dart
/// formatCompactEnglish(150000)      // '1.5L'
/// formatCompactEnglish(25000000)    // '2.5Cr'
/// formatCompactNepali(150000)       // '१.५ लाख'
/// formatCompactNepali(25000000)     // '२.५ करोड'
/// ```

library;

import 'decimal.dart';
import 'digits.dart';
import 'round.dart';
import 'types.dart';
import 'util.dart';

/// Compact suffixes — English (Indian-system): (base, longSuffix, shortSuffix).
const List<(double, String, String)> _compactEn = [
  (1e19, ' mahashankh', 'MS'),
  (1e17, ' shankh', 'S'),
  (1e15, ' padma', 'P'),
  (1e13, ' neel', 'N'),
  (1e11, ' kharab', 'Kh'),
  (1e9, ' arab', 'Ar'),
  (1e7, ' crore', 'Cr'),
  (1e5, ' lakh', 'L'),
  (1e3, ' thousand', 'K'),
];

/// Compact suffixes — Nepali Devanagari: (base, suffix).
const List<(double, String)> _compactNe = [
  (1e19, ' महाशंख'),
  (1e17, ' शंख'),
  (1e15, ' पद्म'),
  (1e13, ' नील'),
  (1e11, ' खर्ब'),
  (1e9, ' अर्ब'),
  (1e7, ' करोड'),
  (1e5, ' लाख'),
  (1e3, ' हजार'),
];

/// English compact format using Indian/Nepali scales.
///
/// ```dart
/// formatCompactEnglish(1234)                    // '1.2K'
/// formatCompactEnglish(1234, long: true)        // '1.2 thousand'
/// formatCompactEnglish(125000)                  // '1.3L'
/// formatCompactEnglish(25000000)                // '2.5Cr'
/// formatCompactEnglish(25000000, long: true)    // '2.5 crore'
/// ```
String formatCompactEnglish(num value, {int precision = 1, bool long = false}) {
  ensureFiniteNumber(value, 'formatCompactEnglish');
  final sign = value < 0 ? '-' : '';
  final abs = value.abs();
  for (final (base, longSfx, shortSfx) in _compactEn) {
    if (abs >= base) {
      final rounded = roundPaisa(abs / base, RoundingMode.halfUp, precision);
      return '$sign${jsNumToString(rounded)}${long ? longSfx : shortSfx}';
    }
  }
  return '$sign${jsNumToString(roundPaisa(abs, RoundingMode.halfUp, precision))}';
}

/// Nepali Devanagari compact format with full Devanagari digits and scale
/// words.
///
/// ```dart
/// formatCompactNepali(1234)      // '१.२ हजार'
/// formatCompactNepali(125000)    // '१.३ लाख'
/// formatCompactNepali(25000000)  // '२.५ करोड'
/// ```
String formatCompactNepali(num value, {int precision = 1}) {
  ensureFiniteNumber(value, 'formatCompactNepali');
  final sign = value < 0 ? '-' : '';
  final abs = value.abs();
  for (final (base, suffix) in _compactNe) {
    if (abs >= base) {
      final rounded = roundPaisa(abs / base, RoundingMode.halfUp, precision);
      return '$sign${toDevanagariDigits(jsNumToString(rounded))}$suffix';
    }
  }
  return '$sign${toDevanagariDigits(jsNumToString(roundPaisa(abs, RoundingMode.halfUp, precision)))}';
}
