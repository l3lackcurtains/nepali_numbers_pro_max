/// Ordinals: `1st / 2nd / 3rd / …` and `पहिलो / दोस्रो / तेस्रो / …`.
///
/// Nepali ordinals 1–10 are irregular (lookup table). 11+ falls back to
/// `<cardinal>औँ` ("eleventh" → `एघारऔँ`).
///
/// ```dart
/// toNepaliOrdinal(1)   // 'पहिलो'
/// toNepaliOrdinal(11)  // 'एघारऔँ'
/// toEnglishOrdinal(21) // '21st'
/// ```

library;

import 'constants.dart';
import 'util.dart';
import 'words.dart';

/// Nepali ordinal word. For 1–10 returns the irregular form; 11+ appends
/// `औँ` to the cardinal word.
String toNepaliOrdinal(num n) {
  ensureFiniteNumber(n, 'toNepaliOrdinal');
  if (n != n.truncate() || n < 1) {
    throw RangeError('toNepaliOrdinal: positive integer required, got $n');
  }
  final i = n.toInt();
  if (i <= 10) return kNepaliOrdinalsLow[i];
  return '${toNepaliWords(i)}औँ';
}

/// English ordinal suffix form (`1st`, `2nd`, `3rd`, `4th`, …).
///
/// ```dart
/// toEnglishOrdinal(1)   // '1st'
/// toEnglishOrdinal(22)  // '22nd'
/// toEnglishOrdinal(113) // '113th'
/// ```
String toEnglishOrdinal(num n) {
  ensureFiniteNumber(n, 'toEnglishOrdinal');
  if (n != n.truncate() || n < 0) {
    throw RangeError('toEnglishOrdinal: non-negative integer required, got $n');
  }
  final i = n.toInt();
  final lastTwo = i % 100;
  if (lastTwo >= 11 && lastTwo <= 13) return '${i}th';
  switch (i % 10) {
    case 1:
      return '${i}st';
    case 2:
      return '${i}nd';
    case 3:
      return '${i}rd';
    default:
      return '${i}th';
  }
}
