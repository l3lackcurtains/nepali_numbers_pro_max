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

import 'dart:math' as math;

import 'types.dart';
import 'util.dart';

/// 1 rupee = 100 paisa.
final BigInt _scale = BigInt.from(100);

/// Round [amount] (rupees) to a given decimal precision.
/// Default precision = 2 (paisa). Default mode = [RoundingMode.halfUp].
///
/// ```dart
/// roundPaisa(123.456)                      // 123.46
/// roundPaisa(123.455, RoundingMode.halfEven) // 123.46 (banker's)
/// roundPaisa(123.4)                        // 123.4
/// ```
num roundPaisa(num amount,
    [RoundingMode mode = RoundingMode.halfUp, int precision = 2]) {
  ensureFiniteNumber(amount, 'roundPaisa');
  if (precision < 0) {
    throw RangeError(
      'roundPaisa: precision must be a non-negative integer, got $precision',
    );
  }
  final factor = math.pow(10, precision).toDouble();
  final scaled = amount * factor;
  double rounded;
  switch (mode) {
    case RoundingMode.halfUp:
      rounded = scaled >= 0
          ? (scaled + 0.5).floorToDouble()
          : -(-scaled + 0.5).floorToDouble();
      break;
    case RoundingMode.halfDown:
      rounded = scaled >= 0
          ? (scaled - 0.5).ceilToDouble()
          : -(-scaled - 0.5).ceilToDouble();
      break;
    case RoundingMode.halfEven:
      final floor = scaled.floorToDouble();
      final diff = scaled - floor;
      if (diff < 0.5) {
        rounded = floor;
      } else if (diff > 0.5) {
        rounded = floor + 1;
      } else {
        rounded = floor % 2 == 0 ? floor : floor + 1;
      }
      break;
    case RoundingMode.ceil:
      rounded = scaled.ceilToDouble();
      break;
    case RoundingMode.floor:
      rounded = scaled.floorToDouble();
      break;
    case RoundingMode.trunc:
      rounded = scaled.truncateToDouble();
      break;
  }
  return rounded / factor;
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
/// Uses round-half-away-from-zero for sub-paisa noise.
BigInt rupeeToPaisa(num rupee) {
  ensureFiniteNumber(rupee, 'rupeeToPaisa');
  final sign = rupee < 0 ? -1 : 1;
  final abs = rupee.abs();
  final paisa = (abs * 100).round();
  return BigInt.from(sign * paisa);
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
num addAmount(num a, num b) =>
    paisaToRupee(rupeeToPaisa(a) + rupeeToPaisa(b));

/// Subtract [b] from [a] in integer-paisa space.
num subtractAmount(num a, num b) =>
    paisaToRupee(rupeeToPaisa(a) - rupeeToPaisa(b));

/// Multiply rupee amount by a scalar factor; result is rounded to paisa.
num multiplyAmount(num a, num factor,
    [RoundingMode mode = RoundingMode.halfUp]) {
  ensureFiniteNumber(a, 'multiplyAmount');
  ensureFiniteNumber(factor, 'multiplyAmount');
  return roundPaisa(a * factor, mode);
}

/// Divide rupee amount by a scalar; result is rounded to paisa.
num divideAmount(num a, num divisor,
    [RoundingMode mode = RoundingMode.halfUp]) {
  ensureFiniteNumber(a, 'divideAmount');
  ensureFiniteNumber(divisor, 'divideAmount');
  if (divisor == 0) throw RangeError('divideAmount: divisor is zero');
  return roundPaisa(a / divisor, mode);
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
