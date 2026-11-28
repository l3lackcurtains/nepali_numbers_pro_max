/// Rounding and paisa-safe arithmetic.
///
/// Internally amounts are tracked in **integer paisa** (BigInt-backed) to
/// sidestep IEEE-754 drift on `0.1 + 0.2 == 0.30000000000000004`. The exposed
/// helpers convert to/from rupees safely.
///
/// ```dart
/// roundPaisa(123.456)        // 123.46
/// rupeeToPaisa(1.23)         // BigInt.parse('123')
/// paisaToRupee(123)          // 1.23
/// splitRupeePaisa(1234.56)   // RupeePaisa(1234, 56, negative: false)
/// ```

library;

import 'decimal.dart';
import 'types.dart';
import 'util.dart';

/// 1 rupee = 100 paisa.
final BigInt _scale = BigInt.from(100);

/// Round [amount] (rupees) to a given decimal precision.
/// Default precision = 2 (paisa). Default mode = [RoundingMode.halfUp].
///
/// Rounding is **decimal-exact**: the number is read through its shortest
/// decimal representation (`value.toString()`), so `1.005` rounds to `1.01`
/// instead of the `1.00` that naive `round(x * 100)` produces (the binary
/// value of `1.005` is `1.00499999999999989…`). [rupeeToPaisa] and
/// `parseAmount` use the same semantics, so formatting and parsing agree.
///
/// Modes (applied to the absolute value, then re-signed):
/// - [RoundingMode.halfUp]   — ties **away from zero** (the invoicing
///   convention): `-1.005` → `-1.01`
/// - [RoundingMode.halfDown] — ties **toward zero**: `-1.005` → `-1.00`
/// - [RoundingMode.halfEven] — ties to the nearest even digit (banker's
///   rounding): `-1.005` → `-1.00`, `-1.015` → `-1.02`
/// - [RoundingMode.ceil] — toward +∞: `-1.5` → `-1`
/// - [RoundingMode.floor] — toward −∞: `-1.5` → `-2`
/// - [RoundingMode.trunc] — toward zero: `-1.5` → `-1`
///
/// The sign of the result follows the *rounded* magnitude, so a negative
/// amount that rounds to zero has no sign at all.
///
/// ```dart
/// roundPaisa(123.456)                      // 123.46
/// roundPaisa(123.455, RoundingMode.halfEven) // 123.46 (banker's)
/// roundPaisa(1.005)                        // 1.01
/// roundPaisa(123.4)                        // 123.4
/// ```
num roundPaisa(
  num amount, [
  RoundingMode mode = RoundingMode.halfUp,
  int precision = 2,
]) {
  ensureFiniteNumber(amount, 'roundPaisa');
  if (precision < 0) {
    throw RangeError(
      'roundPaisa: precision must be a non-negative integer, got $precision',
    );
  }
  final original = toDecimalParts(amount);
  final parts = roundDecimalParts(original, precision, mode);
  final value = double.parse(formatDecimalParts(parts, precision));
  // Keep the sign of a negative zero the way the reference implementation does.
  return original.negative && value == 0 ? -0.0 : value;
}

/// Round [amount] to the nearest integer multiple of a scale (e.g. nearest
/// 1000 for "in thousands" reporting, or 100000 for "in lakhs").
num roundToScale(
  num amount,
  num scale, [
  RoundingMode mode = RoundingMode.halfUp,
]) {
  ensureFiniteNumber(amount, 'roundToScale');
  if (scale <= 0 || !scale.isFinite) {
    throw RangeError('roundToScale: scale must be positive, got $scale');
  }
  return roundPaisa(amount / scale, mode, 0) * scale;
}

/// Convert a rupee amount (num) into BigInt paisa, exact to the paisa.
/// Uses the same decimal-exact semantics as [roundPaisa] (so `1.005` →
/// `101n`, matching `parseAmount('1.005')`).
BigInt rupeeToPaisa(num rupee) {
  ensureFiniteNumber(rupee, 'rupeeToPaisa');
  final parts = toDecimalParts(rupee);
  final magnitude = BigInt.parse(parts.intPart + parts.fracPart);
  final denominator = BigInt.from(10).pow(parts.fracPart.length);
  final signed = parts.negative ? -magnitude : magnitude;
  return roundRationalToInt(signed * _scale, denominator, RoundingMode.halfUp);
}

/// Convert BigInt paisa back into a rupee `double` (lossy for huge values).
double paisaToRupee(BigInt paisa) => paisa.toDouble() / 100;

/// Split a rupee amount into its integer rupee part (BigInt) and integer
/// paisa part (0–99), plus a sign flag.
///
/// ```dart
/// splitRupeePaisa(1234.56)  // RupeePaisa(1234, 56, negative: false)
/// splitRupeePaisa(-7.05)    // RupeePaisa(7, 5, negative: true)
/// ```
RupeePaisa splitRupeePaisa(num amount) {
  ensureFiniteNumber(amount, 'splitRupeePaisa');
  final negative = amount < 0;
  final totalPaisa = rupeeToPaisa(amount.abs());
  return RupeePaisa(
    totalPaisa ~/ _scale,
    (totalPaisa % _scale).toInt(),
    negative,
  );
}

/// Add two rupee amounts in integer-paisa space (no FP drift).
num addAmount(num a, num b) => paisaToRupee(rupeeToPaisa(a) + rupeeToPaisa(b));

/// Subtract [b] from [a] in integer-paisa space.
num subtractAmount(num a, num b) =>
    paisaToRupee(rupeeToPaisa(a) - rupeeToPaisa(b));

/// Multiply rupee amount by a scalar factor; result is rounded to paisa.
/// The multiplication is done in paisa space (exact BigInt math), so no
/// binary drift can creep into the result.
num multiplyAmount(
  num a,
  num factor, [
  RoundingMode mode = RoundingMode.halfUp,
]) {
  ensureFiniteNumber(a, 'multiplyAmount');
  ensureFiniteNumber(factor, 'multiplyAmount');
  final ratio = toDecimalRatio(factor);
  final paisa = rupeeToPaisa(a);
  return paisaToRupee(
    roundRationalToInt(paisa * ratio.numerator, ratio.denominator, mode),
  );
}

/// Divide rupee amount by a scalar; result is rounded to paisa.
/// The division is done in paisa space (exact BigInt math).
num divideAmount(
  num a,
  num divisor, [
  RoundingMode mode = RoundingMode.halfUp,
]) {
  ensureFiniteNumber(a, 'divideAmount');
  ensureFiniteNumber(divisor, 'divideAmount');
  if (divisor == 0) throw RangeError('divideAmount: divisor is zero');
  final ratio = toDecimalRatio(divisor);
  final paisa = rupeeToPaisa(a);
  return paisaToRupee(
    roundRationalToInt(paisa * ratio.denominator, ratio.numerator, mode),
  );
}

/// Split a rupee amount into [n] parts that sum exactly to the original
/// (penny-rounding pattern from dinero.js — no rupee is lost to rounding).
///
/// ```dart
/// splitAmount(10, 3)   // [3.34, 3.33, 3.33]
/// ```
List<num> splitAmount(num amount, int n) {
  ensureFiniteNumber(amount, 'splitAmount');
  if (n <= 0) {
    throw RangeError('splitAmount: n must be a positive integer, got $n');
  }
  final totalPaisa = rupeeToPaisa(amount);
  final negative = totalPaisa.isNegative;
  final absPaisa = negative ? -totalPaisa : totalPaisa;
  final bn = BigInt.from(n);
  final base = absPaisa ~/ bn;
  final remainder = (absPaisa % bn).toInt();
  final parts = <num>[];
  for (var i = 0; i < n; i++) {
    final extra = i < remainder ? BigInt.one : BigInt.zero;
    final partPaisa = base + extra;
    final signed = negative ? -partPaisa : partPaisa;
    parts.add(paisaToRupee(signed));
  }
  return parts;
}

/// Format [n] to fixed decimal places without IEEE-754 drift.
/// Returns a plain number; round to paisa for cosmetic output.
num toFixedAmount(num n, [int decimals = 2]) =>
    roundPaisa(n, RoundingMode.halfUp, decimals);
