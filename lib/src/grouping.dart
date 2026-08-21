/// Number grouping (a.k.a. comma formatting).
///
/// The Nepali / Indian convention is **3-2-2-2…** from the right —
/// `1,23,45,67,890` not `1,234,567,890`. Western style (`123,456,789`) is
/// provided alongside for cases where the consumer wants a side-by-side
/// comparison.
///
/// All functions are string-pure (no `Intl.NumberFormat` dependency) so they
/// behave identically across platforms.
///
/// ```dart
/// groupNepali(12345678)            // '1,23,45,678'
/// groupWestern(12345678)           // '12,345,678'
/// groupNepaliDevanagari(12345678)  // '१,२३,४५,६७८'
/// groupNepali(123456.789)          // '1,23,456.789'
/// ```

library;

import 'digits.dart';
import 'util.dart';

/// The result of [compareGrouping].
typedef GroupingComparison = ({String nepali, String western});

/// Convert numeric input to its sign + integer + fraction string parts.
({String sign, String intPart, String fracPart}) _splitParts(Object n) {
  if (n is BigInt) {
    return n.isNegative
        ? (sign: '-', intPart: (-n).toString(), fracPart: '')
        : (sign: '', intPart: n.toString(), fracPart: '');
  }
  final raw = switch (n) {
    num() when n.isFinite => jsNumToString(n),
    num() => throw RangeError('grouping: non-finite number $n'),
    String s => s.trim(),
    _ => throw ArgumentError(
        'grouping: expected num, BigInt, or String, got ${n.runtimeType}',
      ),
  };
  final negative = raw.startsWith('-');
  final stripped = negative
      ? raw.substring(1)
      : raw.startsWith('+')
          ? raw.substring(1)
          : raw;
  final dotIdx = stripped.indexOf('.');
  if (dotIdx == -1) {
    return (sign: negative ? '-' : '', intPart: stripped, fracPart: '');
  }
  return (
    sign: negative ? '-' : '',
    intPart: stripped.substring(0, dotIdx),
    fracPart: stripped.substring(dotIdx + 1),
  );
}

/// Apply 3-2-2-2 grouping to a digit string [intPart] (no sign, no decimal).
String _applyIndianGrouping(String intPart, String sep) {
  if (intPart.length <= 3) return intPart;
  final head = intPart.substring(0, intPart.length - 3);
  final tail = intPart.substring(intPart.length - 3);
  final buf = StringBuffer();
  // Walk the head from the right in 2-digit chunks.
  final firstCut = head.length % 2 == 0 ? 2 : head.length % 2;
  var i = 0;
  if (firstCut > 0) {
    buf.write(head.substring(0, firstCut));
    i = firstCut;
  }
  for (; i < head.length; i += 2) {
    if (buf.isNotEmpty) buf.write(sep);
    buf.write(head.substring(i, i + 2));
  }
  return '$buf$sep$tail';
}

/// Apply 3-3-3 (Western) grouping to a digit string.
String _applyWesternGrouping(String intPart, String sep) {
  if (intPart.length <= 3) return intPart;
  final groups = <String>[];
  for (var i = intPart.length; i > 0; i -= 3) {
    final start = i - 3 < 0 ? 0 : i - 3;
    groups.insert(0, intPart.substring(start, i));
  }
  return groups.join(sep);
}

/// Indian-style 3-2-2-2 grouping with ASCII digits. NPR/INR convention.
///
/// ```dart
/// groupNepali(12345678)   // '1,23,45,678'
/// groupNepali(-1234.5)    // '-1,234.5'
/// groupNepali(BigInt.zero) // '0'
/// ```
String groupNepali(Object n, {String separator = ',', String decimal = '.'}) {
  final parts = _splitParts(n);
  final grouped = _applyIndianGrouping(parts.intPart, separator);
  return parts.fracPart.isEmpty
      ? '${parts.sign}$grouped'
      : '${parts.sign}$grouped$decimal${parts.fracPart}';
}

/// Indian-style grouping rendered in Devanagari digits (`१,२३,४५,६७८`).
String groupNepaliDevanagari(
  Object n, {
  String separator = ',',
  String decimal = '.',
}) =>
    toDevanagariDigits(groupNepali(n, separator: separator, decimal: decimal));

/// Western 3-3-3 grouping (`12,345,678`). Provided for completeness — most
/// Nepali contexts want [groupNepali] instead.
String groupWestern(
  Object n, {
  String separator = ',',
  String decimal = '.',
}) {
  final parts = _splitParts(n);
  final grouped = _applyWesternGrouping(parts.intPart, separator);
  return parts.fracPart.isEmpty
      ? '${parts.sign}$grouped'
      : '${parts.sign}$grouped$decimal${parts.fracPart}';
}

/// Side-by-side comparison helper — useful for invoices that show both
/// conventions, or for documentation.
///
/// ```dart
/// compareGrouping(12345678)
/// // (nepali: '1,23,45,678', western: '12,345,678')
/// ```
GroupingComparison compareGrouping(Object n) =>
    (nepali: groupNepali(n), western: groupWestern(n));
