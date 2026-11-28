/// Internal exact-decimal helpers.
///
/// Money maths needs *decimal* semantics, not binary ones. `1.005` is stored
/// as `1.00499999999999989…`, so the classic `round(x * 100) / 100` trick
/// rounds it to `1.00` — a value nobody typed and nobody wants.
///
/// These helpers work on the **shortest round-trip decimal representation**
/// of a double (`value.toString()` — the digits the user actually typed) and
/// do every computation on digit strings / BigInt, so no binary drift can
/// leak into a rupee amount. The same semantics are used by `roundPaisa`,
/// `rupeeToPaisa` and `parseAmount`, which keeps formatting and parsing in
/// agreement.
///
/// This module is internal — it is not exported from the package entry point.

library;

import 'types.dart';

/// A decimal value split into sign + digit strings.
class DecimalParts {
  /// True when the value is negative (`-0` counts as positive).
  final bool negative;

  /// Integer digits — no sign, no decimal point, no leading zeros.
  final String intPart;

  /// Fraction digits — no decimal point. May be empty.
  final String fracPart;

  const DecimalParts({
    required this.negative,
    required this.intPart,
    required this.fracPart,
  });

  @override
  String toString() =>
      'DecimalParts(negative: $negative, intPart: $intPart, fracPart: $fracPart)';
}

/// An exact decimal value expressed as `numerator / denominator`.
class DecimalRatio {
  /// Signed integer numerator.
  final BigInt numerator;

  /// Strictly positive power-of-ten denominator.
  final BigInt denominator;

  const DecimalRatio(this.numerator, this.denominator);

  @override
  String toString() =>
      'DecimalRatio(numerator: $numerator, denominator: $denominator)';
}

/// Matches `1`, `1.5`, `1e21`, `1.5e-7` — in ASCII *or* Devanagari digits.
// A mantissa may omit the integer digits (`.5e2`) or the fraction digits
// (`1.e2`) — both are valid numeric literals. At least one digit must exist
// overall; expandExponential enforces that below.
final RegExp _exponentialRE = RegExp(
  r'^([+-]?)([0-9०-९]*)(?:\.([0-9०-९]*))?[eE]([+-]?[0-9०-९]+)$',
);

/// Numeric value of a single ASCII or Devanagari digit, or `-1`.
int _digitValue(String ch) {
  final code = ch.codeUnitAt(0);
  if (code >= 0x30 && code <= 0x39) return code - 0x30;
  if (code >= 0x0966 && code <= 0x096f) return code - 0x0966;
  return -1;
}

/// Expand exponential notation (`1e+21`, `1.5e-7`) into a plain decimal
/// string. Input without an exponent is returned unchanged. Works for ASCII
/// and Devanagari digits alike.
String expandExponential(String input) {
  final m = _exponentialRE.firstMatch(input);
  if (m == null) return input;
  final leadingSign = m.group(1) == '-' ? '-' : '';
  final intPart = m.group(2) ?? '';
  final fracPart = m.group(3) ?? '';
  final expText = m.group(4)!;
  // `.e2` matched the shape but has no digits — leave it untouched so the
  // caller can report it as invalid.
  if (intPart.isEmpty && fracPart.isEmpty) return input;
  final sign = expText.startsWith('-') ? -1 : 1;
  var exponent = 0;
  for (final ch in expText.replaceFirst(RegExp(r'^[+-]'), '').split('')) {
    final value = _digitValue(ch);
    if (value < 0) return input;
    exponent = exponent * 10 + value;
  }
  exponent *= sign;
  final digits = intPart + fracPart;
  // Keep generated digits in the same script as the mantissa, otherwise
  // `१.५e२` expands to `१५0` (Devanagari + ASCII zero).
  final zero = digits.contains(RegExp(r'[०-९]')) ? '०' : '0';
  final pointAt = intPart.length + exponent;
  final String body;
  if (pointAt <= 0) {
    body = '$zero.${zero * -pointAt}$digits';
  } else if (pointAt >= digits.length) {
    body = digits + zero * (pointAt - digits.length);
  } else {
    body = '${digits.substring(0, pointAt)}.${digits.substring(pointAt)}';
  }
  return '$leadingSign$body';
}

/// JavaScript-style number → string for cosmetic output: whole values render
/// without a trailing `.0` (`99.0` → `'99'`), fractional values use the
/// shortest round-trip form (`1.5` → `'1.5'`), and exponent notation is
/// expanded (`1e+21` → `'1000000000000000000000'`) so that exponent markers
/// never leak into user-visible output.
String jsNumToString(num v) {
  if (v is int) return v.toString();
  final d = v.toDouble();
  if (!d.isFinite) {
    throw RangeError('jsNumToString: expected a finite number, got $v');
  }
  if (d == 0) return '0';
  var s = d.toString();
  if (s.endsWith('.0')) s = s.substring(0, s.length - 2);
  final eIdx = s.indexOf('e');
  if (eIdx == -1) return s;
  final sign = s.startsWith('-') ? '-' : '';
  final mantissa = sign == '-' ? s.substring(1, eIdx) : s.substring(0, eIdx);
  return '$sign${expandExponential('$mantissa${s.substring(eIdx)}')}';
}

/// Split a finite number into sign + decimal digit strings, using its
/// shortest round-trip representation so that `1.005` keeps its `1.005`
/// digits instead of the binary `1.00499999999999989…`.
DecimalParts toDecimalParts(num value) {
  if (!value.isFinite) {
    throw RangeError('toDecimalParts: expected a finite number, got $value');
  }
  final negative = value < 0;
  final text = expandExponential(jsNumToString(value.abs()));
  final dot = text.indexOf('.');
  final intPart = dot == -1 ? text : text.substring(0, dot);
  final fracPart = dot == -1 ? '' : text.substring(dot + 1);
  return DecimalParts(
    negative: negative,
    intPart: intPart.isEmpty ? '0' : intPart,
    fracPart: fracPart,
  );
}

/// Convert a finite number into an exact `numerator / denominator` ratio.
DecimalRatio toDecimalRatio(num value) {
  final parts = toDecimalParts(value);
  final magnitude = BigInt.parse(parts.intPart + parts.fracPart);
  return DecimalRatio(
    parts.negative ? -magnitude : magnitude,
    BigInt.from(10).pow(parts.fracPart.length),
  );
}

/// Round the rational `numerator / denominator` to an integer using [mode].
///
/// - [RoundingMode.halfUp]   — ties away from zero (the invoicing convention)
/// - [RoundingMode.halfDown] — ties toward zero
/// - [RoundingMode.halfEven] — ties to the nearest even integer (banker's)
/// - [RoundingMode.ceil] / [RoundingMode.floor] — toward +∞ / −∞
/// - [RoundingMode.trunc]     — toward zero
BigInt roundRationalToInt(
  BigInt numerator,
  BigInt denominator,
  RoundingMode mode,
) {
  if (denominator == BigInt.zero) {
    throw RangeError('roundRationalToInt: denominator is zero');
  }
  var num = numerator;
  var den = denominator;
  if (den.isNegative) {
    num = -num;
    den = -den;
  }
  final quotient = num ~/ den;
  final remainder = num.remainder(den);
  if (remainder == BigInt.zero) return quotient;
  final magnitude = remainder.isNegative ? -remainder : remainder;
  final twice = magnitude * BigInt.two;
  final awayFromZero = num.isNegative ? -BigInt.one : BigInt.one;
  switch (mode) {
    case RoundingMode.halfUp:
      return twice >= den ? quotient + awayFromZero : quotient;
    case RoundingMode.halfDown:
      return twice > den ? quotient + awayFromZero : quotient;
    case RoundingMode.halfEven:
      if (twice > den) return quotient + awayFromZero;
      if (twice < den) return quotient;
      return quotient.remainder(BigInt.two) != BigInt.zero
          ? quotient + awayFromZero
          : quotient;
    case RoundingMode.ceil:
      return num > BigInt.zero ? quotient + BigInt.one : quotient;
    case RoundingMode.floor:
      return num > BigInt.zero ? quotient : quotient - BigInt.one;
    case RoundingMode.trunc:
      return quotient;
  }
}

/// Round decimal parts to exactly [precision] fraction digits.
/// The sign follows the *rounded* magnitude, so `-0.001` → `0.00`.
DecimalParts roundDecimalParts(
  DecimalParts parts,
  int precision,
  RoundingMode mode,
) {
  final magnitude = BigInt.parse(parts.intPart + parts.fracPart);
  final denominator = BigInt.from(10).pow(parts.fracPart.length);
  final scale = BigInt.from(10).pow(precision);
  final signed = parts.negative ? -magnitude : magnitude;
  final rounded = roundRationalToInt(signed * scale, denominator, mode);
  final negative = rounded.isNegative;
  final digits = (negative ? -rounded : rounded).toString().padLeft(
    precision + 1,
    '0',
  );
  final cut = digits.length - precision;
  return DecimalParts(
    negative: negative,
    intPart: digits.substring(0, cut),
    fracPart: precision > 0 ? digits.substring(cut) : '',
  );
}

/// Render decimal parts as a fixed-point string with [precision] decimals.
String formatDecimalParts(DecimalParts parts, int precision) {
  final frac = precision > 0 ? parts.fracPart.padRight(precision, '0') : '';
  final sign = parts.negative ? '-' : '';
  return precision > 0
      ? '$sign${parts.intPart}.$frac'
      : '$sign${parts.intPart}';
}
