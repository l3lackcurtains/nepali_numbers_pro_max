/// Devanagari ↔ ASCII digit conversion. String-preserving — only digit
/// characters are transliterated; punctuation, whitespace, and letters pass
/// through unchanged.
///
/// ```dart
/// toDevanagariDigits('Rs. 1,234.56')   // 'Rs. १,२३४.५६'
/// toAsciiDigits('रु. १,२३४.५६')        // 'रु. 1,234.56'
/// detectScript('12,345')               // DigitScript.ascii
/// detectScript('१२,३४५')               // DigitScript.devanagari
/// detectScript('12,३४५')               // DigitScript.mixed
/// ```

library;

import 'decimal.dart';
import 'types.dart';
import 'util.dart';

/// Coerce [num] / [BigInt] / [String] input to its string form.
String inputToString(Object input) {
  if (input is String) return input;
  if (input is BigInt) return input.toString();
  if (input is num) return jsNumToString(input);
  throw ArgumentError(
    'expected num, BigInt, or String, got ${input.runtimeType}',
  );
}

/// Convert any digits in [input] to Devanagari (०-९). Other chars pass
/// through.
String toDevanagariDigits(Object input) {
  final s = inputToString(input);
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    buf.write(asciiCharToDevanagari(ch) ?? ch);
  }
  return buf.toString();
}

/// Convert any digits in [input] to ASCII (0-9). Other chars pass through.
String toAsciiDigits(Object input) {
  final s = inputToString(input);
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    buf.write(devanagariCharToAscii(ch) ?? ch);
  }
  return buf.toString();
}

/// Single-char Devanagari → ASCII. Throws if [ch] is not a Devanagari digit.
String toAsciiChar(String ch) {
  final r = devanagariCharToAscii(ch);
  if (r == null) {
    throw ArgumentError('toAsciiChar: not a Devanagari digit: "$ch"');
  }
  return r;
}

/// Single-char ASCII → Devanagari. Throws if [ch] is not an ASCII digit.
String toDevanagariChar(String ch) {
  final r = asciiCharToDevanagari(ch);
  if (r == null) {
    throw ArgumentError('toDevanagariChar: not an ASCII digit: "$ch"');
  }
  return r;
}

/// Classify the digit content of [s] (non-digit characters are ignored):
///  - [DigitScript.ascii] — only ASCII digits present
///  - [DigitScript.devanagari] — only Devanagari digits present
///  - [DigitScript.mixed] — both kinds present
///  - [DigitScript.none] — no digits at all
DigitScript detectScript(String s) {
  var asc = false;
  var dev = false;
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    if (isAsciiDigit(ch)) {
      asc = true;
    } else if (isDevanagariDigit(ch)) {
      dev = true;
    }
    if (asc && dev) return DigitScript.mixed;
  }
  if (asc) return DigitScript.ascii;
  if (dev) return DigitScript.devanagari;
  return DigitScript.none;
}

/// Force all digits in [s] into a single script. Non-digit characters are
/// preserved verbatim.
///
/// ```dart
/// normalizeDigits('12३४', toDevanagari: false)  // '1234'
/// normalizeDigits('12३४')                       // '१२३४'
/// ```
String normalizeDigits(String s, {bool toDevanagari = true}) =>
    toDevanagari ? toDevanagariDigits(s) : toAsciiDigits(s);

/// True if every character of [s] is an ASCII digit.
bool isAllAsciiDigits(String s) {
  if (s.isEmpty) return false;
  for (var i = 0; i < s.length; i++) {
    if (!isAsciiDigit(s[i])) return false;
  }
  return true;
}

/// True if every character of [s] is a Devanagari digit.
bool isAllDevanagariDigits(String s) {
  if (s.isEmpty) return false;
  for (var i = 0; i < s.length; i++) {
    if (!isDevanagariDigit(s[i])) return false;
  }
  return true;
}
