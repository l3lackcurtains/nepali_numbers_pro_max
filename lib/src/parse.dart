/// Parsing — both **words → number** (the inverse of `words.dart`) and
/// **string amount → numeric** (handles Devanagari, NPR symbols, and Indian
/// grouping).
///
/// ```dart
/// parseNepaliWords('एक करोड पच्चीस लाख')   // BigInt.parse('12500000')
/// parseEnglishWordsNepaliSystem('one crore twenty-five lakh')
/// // BigInt.parse('12500000')
/// parseAmount('रु. १,२३,४५६.७८')
/// // ParsedAmount(paisa: 12345678, value: 123456.78, negative: false)
/// ```

library;

import 'constants.dart';
import 'currency.dart';
import 'digits.dart';
import 'types.dart';

// ─── words → number ───

final Map<String, BigInt> _neWordToValue = _buildNeWordMap();

Map<String, BigInt> _buildNeWordMap() {
  final m = <String, BigInt>{};
  // 0–99
  for (var i = 0; i < kNepaliOnes.length; i++) {
    m[kNepaliOnes[i]] = BigInt.from(i);
  }
  // hundred
  m[kNepaliHundred] = BigInt.from(100);
  // scales
  for (final s in kScales) {
    m[s.nameNe] = BigInt.from(10).pow(s.power);
  }
  return m;
}

final Map<String, BigInt> _enWordToValue = _buildEnWordMap();

Map<String, BigInt> _buildEnWordMap() {
  final m = <String, BigInt>{};
  for (var i = 0; i < kEnglishOnes.length; i++) {
    m[kEnglishOnes[i]] = BigInt.from(i);
  }
  for (var i = 0; i < kEnglishTens.length; i++) {
    final w = kEnglishTens[i];
    if (w.isNotEmpty) m[w] = BigInt.from(i * 10);
  }
  m['hundred'] = BigInt.from(100);
  for (final s in kScales) {
    m[s.nameEn] = BigInt.from(10).pow(s.power);
  }
  return m;
}

/// Parse Nepali words into a BigInt value. Handles `र` connectors, leading
/// `ऋणात्मक` for negatives, embedded ASCII/Devanagari digits, and the
/// rupaiyaa / paisa / matra labels (which are stripped with their associated
/// values).
///
/// For currency strings with both rupee + paisa, use
/// [parseNepaliCurrencyWords] which returns a structured `RupeePaisa`.
///
/// ```dart
/// parseNepaliWords('एक करोड पच्चीस लाख')   // BigInt.parse('12500000')
/// parseNepaliWords('दुई हजार एक सय पच्चीस') // BigInt.parse('2125')
/// ```
BigInt parseNepaliWords(String input) =>
    _parseWordsCore(input, _neWordToValue, [kNegativeNe], [kAndNe]);

/// Parse English (Indian-system) words into a BigInt value.
BigInt parseEnglishWordsNepaliSystem(String input) =>
    _parseWordsCore(input.toLowerCase(), _enWordToValue, [kNegativeEn], [kAndEn]);

final RegExp _wordSeparatorRE = RegExp('[,،।]');
final RegExp _embeddedNumeralRE = RegExp(r'^[0-9०-९]+$');

BigInt _parseWordsCore(
  String input,
  Map<String, BigInt> table,
  List<String> negatives,
  List<String> connectors,
) {
  // Tokenize on whitespace, hyphens, commas. Strip empty.
  final rawTokens = input
      .replaceAll(_wordSeparatorRE, ' ')
      .replaceAll('-', ' ')
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList();
  if (rawTokens.isEmpty) {
    throw FormatException('parseWords: empty input');
  }

  var negative = false;
  // Strip leading negative markers if present.
  while (rawTokens.isNotEmpty && negatives.contains(rawTokens.first)) {
    negative = !negative;
    rawTokens.removeAt(0);
  }
  // Drop connectors and trailing labels (rupees/paisa/matra/only) — those are
  // for currency parsing; in plain word→number we ignore them gracefully.
  final ignore = <String>{
    ...connectors,
    kMatraNe,
    kOnlyEn,
    kRupeeWordNe,
    kRupeeWordEn,
    kPaisaWordNe,
    kPaisaWordEn,
  };

  // Indian-system parse: maintain `current` (segment so far) and `total`.
  // When we hit a scale word ≥ thousand, multiply current and add to total.
  // Hundred is multiplicative-within-segment.
  var total = BigInt.zero;
  var current = BigInt.zero;
  var any = false;

  for (final tok in rawTokens) {
    if (ignore.contains(tok)) continue;
    // Embedded numerals (e.g., "२५ लाख").
    if (_embeddedNumeralRE.hasMatch(tok)) {
      current += BigInt.parse(toAsciiDigits(tok));
      any = true;
      continue;
    }
    final val = table[tok];
    if (val == null) {
      throw FormatException('parseWords: unknown token "$tok"');
    }
    any = true;
    if (val == BigInt.from(100)) {
      current = (current == BigInt.zero ? BigInt.one : current) * val;
    } else if (val >= BigInt.from(1000)) {
      final factor = current == BigInt.zero ? BigInt.one : current;
      total += factor * val;
      current = BigInt.zero;
    } else {
      current += val;
    }
  }
  if (!any) {
    throw FormatException('parseWords: no recognizable words in "$input"');
  }
  total += current;
  return negative ? -total : total;
}

/// Parse Nepali currency words into structured rupee + paisa.
///
/// ```dart
/// parseNepaliCurrencyWords('एक हजार रुपैयाँ पच्चीस पैसा मात्र')
/// // RupeePaisa(1000, 25, negative: false)
/// ```
RupeePaisa parseNepaliCurrencyWords(String input) =>
    _parseCurrencyWordsCore(input, kRupeeWordNe, kPaisaWordNe, _neWordToValue,
        [kNegativeNe], [kAndNe]);

/// Parse English (Indian-system) currency words into structured rupee +
/// paisa.
RupeePaisa parseEnglishCurrencyWordsNepaliSystem(String input) =>
    _parseCurrencyWordsCore(input.toLowerCase(), kRupeeWordEn, kPaisaWordEn,
        _enWordToValue, [kNegativeEn], [kAndEn]);

RupeePaisa _parseCurrencyWordsCore(
  String input,
  String rupeeWord,
  String paisaWord,
  Map<String, BigInt> table,
  List<String> negatives,
  List<String> connectors,
) {
  final rupeeIdx = input.indexOf(rupeeWord);
  final paisaIdx = input.indexOf(paisaWord);

  if (rupeeIdx == -1 && paisaIdx == -1) {
    // No labels — treat whole input as rupees.
    final r = _parseWordsCore(input, table, negatives, connectors);
    return RupeePaisa(r.isNegative ? -r : r, 0, r.isNegative);
  }

  var rupeePart = '';
  var paisaPart = '';
  if (rupeeIdx >= 0 && paisaIdx >= 0) {
    rupeePart = input.substring(0, rupeeIdx);
    paisaPart = rupeeIdx + rupeeWord.length <= paisaIdx
        ? input.substring(rupeeIdx + rupeeWord.length, paisaIdx)
        : '';
  } else if (rupeeIdx >= 0) {
    rupeePart = input.substring(0, rupeeIdx);
  } else {
    paisaPart = input.substring(0, paisaIdx);
  }

  final rupeeVal = rupeePart.trim().isNotEmpty
      ? _parseWordsCore(rupeePart, table, negatives, connectors)
      : BigInt.zero;
  final paisaVal = paisaPart.trim().isNotEmpty
      ? _parseWordsCore(paisaPart, table, negatives, connectors)
      : BigInt.zero;

  final negative = rupeeVal.isNegative || paisaVal.isNegative;
  return RupeePaisa(
    rupeeVal.isNegative ? -rupeeVal : rupeeVal,
    (paisaVal.isNegative ? -paisaVal : paisaVal).toInt(),
    negative,
  );
}

// ─── string amount → numeric ───

final RegExp _groupingJunkRE = RegExp('[,_\\s।]');
final RegExp _plainNumberRE = RegExp(r'^[0-9]+(\.[0-9]+)?$');
final RegExp _neDigitStringRE = RegExp('^[०-९]+([.,][०-९]+)*\$');
final RegExp _asciiDigitStringRE = RegExp(r'^[0-9]+([.,][0-9]+)*$');

/// Parse a possibly-formatted amount string (Devanagari, ASCII, with NPR
/// symbol, Indian commas) into structured paisa-precision data.
///
/// ```dart
/// parseAmount('Rs. 1,23,456.78')
/// // ParsedAmount(paisa: 12345678, value: 123456.78, negative: false)
///
/// parseAmount('रु. १२,३४,५६७.८९')
/// // ParsedAmount(paisa: 123456789, value: 1234567.89, negative: false)
/// ```
ParsedAmount parseAmount(String raw) {
  final original = raw;
  var s = raw.trim();
  if (s.isEmpty) throw ArgumentError('parseAmount: empty input');

  // Strip currency symbols.
  s = stripNprSymbol(s);
  // Convert Devanagari digits.
  s = toAsciiDigits(s);
  // Strip Indian commas / Devanagari punctuation.
  s = s.replaceAll(_groupingJunkRE, '');

  var negative = false;
  if (s.startsWith('(') && s.endsWith(')')) {
    negative = true;
    s = s.substring(1, s.length - 1);
  }
  if (s.startsWith('-')) {
    negative = !negative;
    s = s.substring(1);
  } else if (s.startsWith('+')) {
    s = s.substring(1);
  }

  if (!_plainNumberRE.hasMatch(s)) {
    throw FormatException('parseAmount: cannot parse "$original"');
  }

  final dotIdx = s.indexOf('.');
  String intPart;
  String fracPart;
  if (dotIdx == -1) {
    intPart = s;
    fracPart = '';
  } else {
    intPart = s.substring(0, dotIdx);
    fracPart = s.substring(dotIdx + 1);
  }

  // Round paisa to 2 decimal places (Nepali convention).
  String paisaStr;
  if (fracPart.isEmpty) {
    paisaStr = '00';
  } else if (fracPart.length == 1) {
    paisaStr = '${fracPart}0';
  } else if (fracPart.length == 2) {
    paisaStr = fracPart;
  } else {
    // Round half-up.
    final head = fracPart.substring(0, 2);
    final next = fracPart.codeUnitAt(2) - 48;
    if (next >= 5) {
      final carried = int.parse(head) + 1;
      paisaStr = carried == 100 ? '100' : carried.toString().padLeft(2, '0');
      if (carried == 100) {
        // Carry to rupee.
        paisaStr = '00';
        intPart = (BigInt.parse(intPart) + BigInt.one).toString();
      }
    } else {
      paisaStr = head;
    }
  }

  final paisa = BigInt.parse(intPart) * BigInt.from(100) + BigInt.parse(paisaStr);
  final signedPaisa = negative ? -paisa : paisa;
  return ParsedAmount(
    signedPaisa,
    signedPaisa.toDouble() / 100,
    original,
    negative,
  );
}

/// Soft variant — returns `null` instead of throwing.
ParsedAmount? safeParseAmount(String raw) {
  try {
    return parseAmount(raw);
  } on Object {
    return null;
  }
}

/// Detect whether [raw] looks like a parseable amount (any script).
bool isValidAmount(String raw) => safeParseAmount(raw) != null;

/// True if string contains only Nepali (Devanagari) digits + optional
/// separators/decimal.
bool isValidNepaliDigitString(String s) =>
    s.isNotEmpty && _neDigitStringRE.hasMatch(s);

/// True if string contains only ASCII digits + optional separators/decimal.
bool isValidAsciiNumberString(String s) =>
    s.isNotEmpty && _asciiDigitStringRE.hasMatch(s);

/// Strip Indian-style grouping commas and NPR symbol from a string, returning
/// a canonical numeric string in ASCII digits.
///
/// ```dart
/// canonicalizeAmount('रु. १२,३४,५६७.८९')  // '1234567.89'
/// ```
String canonicalizeAmount(String raw) {
  final parsed = parseAmount(raw);
  final sign = parsed.negative ? '-' : '';
  final absPaisa = parsed.negative ? -parsed.paisa : parsed.paisa;
  final rupee = absPaisa ~/ BigInt.from(100);
  final paisa = absPaisa % BigInt.from(100);
  return '$sign$rupee.${paisa.toString().padLeft(2, '0')}';
}
