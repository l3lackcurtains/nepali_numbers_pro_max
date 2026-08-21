/// Internal helpers shared across modules. Not exported from the package
/// entry — except where they double as standalone utilities.

library;

import 'constants.dart';

/// Convert a single Devanagari digit char to its ASCII counterpart, or `null`.
String? devanagariCharToAscii(String ch) {
  final idx = kDevanagariDigits.indexOf(ch);
  return idx >= 0 ? '$idx' : null;
}

/// Convert a single ASCII digit char to its Devanagari counterpart, or `null`.
String? asciiCharToDevanagari(String ch) {
  final idx = kAsciiDigits.indexOf(ch);
  return idx >= 0 ? kDevanagariDigits[idx] : null;
}

/// True if `ch` is an ASCII digit (`0`-`9`).
bool isAsciiDigit(String ch) => ch.length == 1 && kAsciiDigits.contains(ch);

/// True if `ch` is a Devanagari digit (`०`-`९`).
bool isDevanagariDigit(String ch) =>
    ch.length == 1 && kDevanagariDigits.contains(ch);

/// True if `ch` is any digit (ASCII or Devanagari).
bool isAnyDigit(String ch) => isAsciiDigit(ch) || isDevanagariDigit(ch);

/// Coerce input to a finite number, or throw a clear error.
num ensureFiniteNumber(num n, String fnName) {
  if (!n.isFinite) {
    throw RangeError('$fnName: expected a finite number, got $n');
  }
  return n;
}

/// The result of [absBigInt]: absolute value plus sign flag.
typedef AbsBigInt = ({BigInt abs, bool negative});

/// Convert a num/BigInt/numeric String to a non-negative BigInt absolute
/// value, plus sign flag.
AbsBigInt absBigInt(Object value) {
  if (value is BigInt) {
    return value.isNegative
        ? (abs: -value, negative: true)
        : (abs: value, negative: false);
  }
  if (value is num) {
    if (!value.isFinite) {
      throw RangeError('absBigInt: non-finite number $value');
    }
    final trunc = BigInt.from(value.abs().truncate());
    return (abs: trunc, negative: value.isNegative);
  }
  if (value is String) {
    final s = value.trim();
    if (s.isEmpty) {
      throw ArgumentError('absBigInt: empty string');
    }
    BigInt parseBody(String body) {
      try {
        return BigInt.parse(body);
      } on FormatException {
        throw FormatException(
          'absBigInt: cannot parse "$value" as an integer',
        );
      }
    }

    if (s.startsWith('-')) {
      return (abs: parseBody(s.substring(1)), negative: true);
    }
    if (s.startsWith('+')) {
      return (abs: parseBody(s.substring(1)), negative: false);
    }
    return (abs: parseBody(s), negative: false);
  }
  throw ArgumentError(
    'absBigInt: expected num, BigInt, or String, got ${value.runtimeType}',
  );
}

/// BigInt power of ten.
BigInt bigPow10(int n) => BigInt.from(10).pow(n);

/// The result of [splitIndianGroups].
typedef IndianGroups = ({int small, List<int> pairs});

/// Split a non-negative BigInt into its (last-3-digits) "small part" and
/// an array of 2-digit pairs for the higher scales (हजार, लाख, करोड…).
///
/// Example: `54321987654321` → `{small: 321, pairs: [54, 32, 19, 87, 65, 4]}`
///
/// pairs[0] = thousands segment, pairs[1] = lakhs, pairs[2] = crores, …
IndianGroups splitIndianGroups(BigInt n) {
  if (n.isNegative) throw RangeError('splitIndianGroups: negative input');
  final small = (n % BigInt.from(1000)).toInt();
  var rest = n ~/ BigInt.from(1000);
  final pairs = <int>[];
  final b100 = BigInt.from(100);
  while (rest > BigInt.zero) {
    pairs.add((rest % b100).toInt());
    rest = rest ~/ b100;
  }
  return (small: small, pairs: pairs);
}

/// JavaScript-style number → string for cosmetic output: whole values render
/// without a trailing `.0` (`99.0` → `"99"`), fractional values use the
/// shortest round-trip form (`1.5` → `"1.5"`).
String jsNumToString(num v) {
  if (v is! double) return v.toString();
  if (v.isFinite && v == v.truncateToDouble()) {
    return v.truncate().toString();
  }
  return v.toString();
}
