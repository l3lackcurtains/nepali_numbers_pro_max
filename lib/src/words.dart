/// Number → words generation in both Devanagari (Nepali) and English (Roman).
///
/// Uses the **Indian numbering system** (lakh, crore, arab, …), shared by
/// Nepali. Supports values up to महाशंख (10²¹) via BigInt internally.
///
/// Strict separation by design: **no `locale` option bag**. Function names
/// carry the language: `*Nepali` / `*English…NepaliSystem`.
///
/// ```dart
/// toNepaliWords(12500000)
/// // 'एक करोड पच्चीस लाख'
///
/// toEnglishWordsNepaliSystem(12500000)
/// // 'one crore twenty-five lakh'
///
/// toNepaliCurrencyWords(1234.56)
/// // 'एक हजार दुई सय चौँतीस रुपैयाँ छपन्न पैसा मात्र'
///
/// toEnglishCurrencyWordsNepaliSystem(1234.56)
/// // 'one thousand two hundred thirty-four rupees fifty-six paisa only'
/// ```

library;

import 'constants.dart';
import 'round.dart';
import 'types.dart';
import 'util.dart';

/// Default symbol for the *WithSymbol Nepali variant.
const String kDefaultNeSymbol = 'रु.';

/// Default symbol for the *WithSymbol English variant.
const String kDefaultEnSymbol = 'Rs.';

/// Largest value the Indian scale ladder can spell out: 99 महाशंख … 99 हजार 999
/// (i.e. 10²¹ − 1). Anything larger needs a scale name this ladder does not
/// have, so it is rejected loudly instead of producing a broken sentence.
final BigInt _maxSpellable = BigInt.parse('999999999999999999999');

/// Throw a descriptive error for values the scale ladder cannot represent.
void _assertSpellable(BigInt abs, String fnName) {
  if (abs > _maxSpellable) {
    throw RangeError(
      '$fnName: $abs is beyond the महाशंख scale ladder '
      '(maximum $_maxSpellable)',
    );
  }
}

// ─── Nepali words ───

/// Convert 0–99 to Nepali words via the lookup table.
String _neUnder100(int n) {
  if (n < 0 || n > 99) {
    throw RangeError('_neUnder100: out of range $n');
  }
  return kNepaliOnes[n];
}

/// Convert 0–999 to Nepali words.
String _neUnder1000(int n) {
  if (n < 0 || n > 999) {
    throw RangeError('_neUnder1000: out of range $n');
  }
  if (n == 0) return '';
  if (n < 100) return _neUnder100(n);
  final hundreds = n ~/ 100;
  final rest = n % 100;
  final head = '${_neUnder100(hundreds)} $kNepaliHundred';
  return rest == 0 ? head : '$head ${_neUnder100(rest)}';
}

/// Convert any non-negative num / BigInt / numeric String to Nepali words
/// using the Indian scale ladder (हजार, लाख, करोड, अर्ब, …, महाशंख).
///
/// Negative inputs are prefixed with `ऋणात्मक`.
///
/// Values beyond the महाशंख ladder (10²¹ − 1) are rejected with a
/// [RangeError] instead of producing a broken sentence.
String toNepaliWords(Object value) {
  if (value is num) ensureFiniteNumber(value, 'toNepaliWords');
  final r = absBigInt(value);
  _assertSpellable(r.abs, 'toNepaliWords');
  if (r.abs == BigInt.zero) return kNepaliOnes[0]; // शून्य
  final groups = splitIndianGroups(r.abs);
  final parts = <String>[];
  for (var i = groups.pairs.length - 1; i >= 0; i--) {
    final segment = groups.pairs[i];
    if (segment == 0) continue;
    parts.add('${_neUnder100(segment)} ${kScales[i].nameNe}');
  }
  if (groups.small > 0) parts.add(_neUnder1000(groups.small));
  final body = parts.join(' ');
  return r.negative ? '$kNegativeNe $body' : body;
}

/// Format an [amount] in NPR as full Nepali currency words.
/// Default style: `"<rupees> रुपैयाँ <paisa> पैसा मात्र"`.
///
/// Variants: [toNepaliCurrencyWordsWithoutMatra] (no `मात्र` suffix),
/// [toNepaliCurrencyWordsBare] (no rupaiyaa/paisa labels).
String toNepaliCurrencyWords(num amount) {
  final split = splitRupeePaisa(amount);
  return _formatNeCurrencyWords(split, true, true);
}

/// Currency words without the trailing `मात्र` suffix.
String toNepaliCurrencyWordsWithoutMatra(num amount) {
  final split = splitRupeePaisa(amount);
  return _formatNeCurrencyWords(split, true, false);
}

/// Currency words without the `रुपैयाँ` / `पैसा` labels — bare numerals only.
String toNepaliCurrencyWordsBare(num amount) {
  final split = splitRupeePaisa(amount);
  return _formatNeCurrencyWords(split, false, false);
}

/// Currency words prefixed with an NPR symbol (default `रु.`) — the canonical
/// cheque format used on Nepali invoices.
///
/// ```dart
/// toNepaliCurrencyWordsWithSymbol(150000.50)
/// // 'रु. एक लाख पचास हजार रुपैयाँ पचास पैसा मात्र'
///
/// toNepaliCurrencyWordsWithSymbol(150000, 'NPR')
/// // 'NPR एक लाख पचास हजार रुपैयाँ मात्र'
/// ```
String toNepaliCurrencyWordsWithSymbol(
  num amount, [
  String symbol = kDefaultNeSymbol,
]) => '$symbol ${toNepaliCurrencyWords(amount)}';

String _formatNeCurrencyWords(
  RupeePaisa split,
  bool withLabels,
  bool withMatra,
) {
  final rupeeWords = toNepaliWords(split.rupee);
  final parts = <String>[];
  parts.add(withLabels ? '$rupeeWords $kRupeeWordNe' : rupeeWords);
  if (split.paisa > 0) {
    final paisaWords = _neUnder100(split.paisa);
    parts.add(withLabels ? '$paisaWords $kPaisaWordNe' : paisaWords);
  }
  if (withMatra) parts.add(kMatraNe);
  final body = parts.join(' ');
  return split.negative ? '$kNegativeNe $body' : body;
}

// ─── English (Indian-system) words ───

/// Convert 0–99 to English words.
String _enUnder100(int n) {
  if (n < 0 || n > 99) {
    throw RangeError('_enUnder100: out of range $n');
  }
  if (n < 20) return kEnglishOnes[n];
  final tens = n ~/ 10;
  final ones = n % 10;
  return ones == 0
      ? kEnglishTens[tens]
      : '${kEnglishTens[tens]}-${kEnglishOnes[ones]}';
}

/// Convert 0–999 to English words.
String _enUnder1000(int n) {
  if (n < 0 || n > 999) {
    throw RangeError('_enUnder1000: out of range $n');
  }
  if (n == 0) return '';
  if (n < 100) return _enUnder100(n);
  final hundreds = n ~/ 100;
  final rest = n % 100;
  final head = '${kEnglishOnes[hundreds]} hundred';
  return rest == 0 ? head : '$head ${_enUnder100(rest)}';
}

/// English words using the **Indian** scale ladder
/// (`thousand → lakh → crore → arab → kharab → neel → padma → shankh →
/// mahashankh`).
///
/// For Western-style English (`million`, `billion`), use a dedicated package —
/// this library is intentionally Nepali/Indian-focused.
///
/// Values beyond the महाशंख ladder (10²¹ − 1) are rejected with a
/// [RangeError] instead of producing a broken sentence.
String toEnglishWordsNepaliSystem(Object value) {
  if (value is num) ensureFiniteNumber(value, 'toEnglishWordsNepaliSystem');
  final r = absBigInt(value);
  _assertSpellable(r.abs, 'toEnglishWordsNepaliSystem');
  if (r.abs == BigInt.zero) return kEnglishOnes[0]; // zero
  final groups = splitIndianGroups(r.abs);
  final parts = <String>[];
  for (var i = groups.pairs.length - 1; i >= 0; i--) {
    final segment = groups.pairs[i];
    if (segment == 0) continue;
    parts.add('${_enUnder100(segment)} ${kScales[i].nameEn}');
  }
  if (groups.small > 0) parts.add(_enUnder1000(groups.small));
  final body = parts.join(' ');
  return r.negative ? '$kNegativeEn $body' : body;
}

/// English currency words using the Indian scale ladder. Cheque-style:
/// `'one thousand two hundred thirty-four rupees fifty-six paisa only'`.
String toEnglishCurrencyWordsNepaliSystem(num amount) {
  final split = splitRupeePaisa(amount);
  return _formatEnCurrencyWords(split, true, true);
}

/// Like [toEnglishCurrencyWordsNepaliSystem] but without the trailing
/// `'only'`.
String toEnglishCurrencyWordsWithoutOnly(num amount) {
  final split = splitRupeePaisa(amount);
  return _formatEnCurrencyWords(split, true, false);
}

/// Bare currency words (no `'rupees'` / `'paisa'` labels).
String toEnglishCurrencyWordsBare(num amount) {
  final split = splitRupeePaisa(amount);
  return _formatEnCurrencyWords(split, false, false);
}

/// English currency words prefixed with an NPR symbol (default `Rs.`).
///
/// ```dart
/// toEnglishCurrencyWordsWithSymbol(150000.50)
/// // 'Rs. one lakh fifty thousand rupees fifty paisa only'
///
/// toEnglishCurrencyWordsWithSymbol(150000, 'NPR')
/// // 'NPR one lakh fifty thousand rupees only'
/// ```
String toEnglishCurrencyWordsWithSymbol(
  num amount, [
  String symbol = kDefaultEnSymbol,
]) => '$symbol ${toEnglishCurrencyWordsNepaliSystem(amount)}';

String _formatEnCurrencyWords(
  RupeePaisa split,
  bool withLabels,
  bool withOnly,
) {
  final rupeeWords = toEnglishWordsNepaliSystem(split.rupee);
  final parts = <String>[];
  parts.add(withLabels ? '$rupeeWords $kRupeeWordEn' : rupeeWords);
  if (split.paisa > 0) {
    final paisaWords = _enUnder100(split.paisa);
    parts.add(withLabels ? '$paisaWords $kPaisaWordEn' : paisaWords);
  }
  if (withOnly) parts.add(kOnlyEn);
  final body = parts.join(' ');
  return split.negative ? '$kNegativeEn $body' : body;
}

final RegExp _trailingOnlyRE = RegExp('only\$');

/// Cheque-style English currency words — capitalized first letter, with
/// `'Only'`.
///
/// ```dart
/// toChequeStyleEnglish(1234.56)
/// // 'One thousand two hundred thirty-four rupees fifty-six paisa Only'
/// ```
String toChequeStyleEnglish(num amount) {
  final s = toEnglishCurrencyWordsNepaliSystem(amount);
  final capped = s[0].toUpperCase() + s.substring(1);
  return capped.replaceFirst(_trailingOnlyRE, 'Only');
}
