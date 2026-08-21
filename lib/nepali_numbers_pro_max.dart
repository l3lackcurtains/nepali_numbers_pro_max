/// `nepali_numbers_pro_max` — production-grade Nepali number / NPR currency
/// utility library for Dart & Flutter, with a functional core and an
/// immutable [NepaliMoney] class for chained arithmetic.
///
/// Three layers of API:
///
/// 1. **Functional core** (lightweight, zero deps):
/// ```dart
/// import 'package:nepali_numbers_pro_max/nepali_numbers_pro_max.dart';
///
/// toDevanagariDigits('1234');  // '१२३४'
/// groupNepali(12345678);       // '1,23,45,678'
/// formatNPR(1234.56);          // 'Rs. 1,234.56'
/// toNepaliWords(12500000);     // 'एक करोड पच्चीस लाख'
/// ```
///
/// 2. **Object-oriented** (paisa-precise, chainable):
/// ```dart
/// NepaliMoney.fromRupees(1000)
///     .add(250)
///     .multiply(1.13)
///     .formatNPR();            // 'Rs. 1,412.50'
/// ```
///
/// 3. **Words ↔ number** (parsing both ways):
/// ```dart
/// parseNepaliWords('एक करोड पच्चीस लाख');  // BigInt.parse('12500000')
/// toNepaliCurrencyWords(1234.56);
/// // 'एक हजार दुई सय चौँतीस रुपैयाँ छपन्न पैसा मात्र'
/// ```
library nepali_numbers_pro_max;

// ─── Types & enums ───
export 'src/types.dart';

// ─── Constants ───
export 'src/constants.dart';

// ─── Digit conversion ───
export 'src/digits.dart' hide inputToString;

// ─── Grouping ───
export 'src/grouping.dart';

// ─── Rounding & paisa-safe arithmetic ───
export 'src/round.dart';

// ─── Currency formatting ───
export 'src/currency.dart';

// ─── Words generation ───
export 'src/words.dart';

// ─── Parsing (words → number, string → amount) ───
export 'src/parse.dart';

// ─── Ordinals ───
export 'src/ordinal.dart';

// ─── Fractions ───
export 'src/fraction.dart';

// ─── Compact (1.2K / १.२ लाख) ───
export 'src/compact.dart';

// ─── Percentage ───
export 'src/percent.dart';

// ─── NepaliMoney class ───
export 'src/money.dart';
