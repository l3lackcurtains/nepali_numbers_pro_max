/// `NepaliMoney` — immutable money object backed by integer paisa (BigInt).
///
/// Most utility functions in this package are plain functions; this class is
/// provided as a chainable secondary API for ergonomic flows like:
///
/// ```dart
/// NepaliMoney.fromRupees(1234.56)
///     .add(NepaliMoney.fromRupees(100))
///     .formatNPR();  // 'Rs. 1,334.56'
/// ```
///
/// Internally arithmetic happens in paisa to avoid `0.1 + 0.2` drift.

library;

import 'currency.dart' as fx;
import 'decimal.dart';
import 'parse.dart';
import 'round.dart';
import 'types.dart';
import 'words.dart';

/// Immutable NPR money value with paisa precision and a chainable API.
///
/// ```dart
/// final m = NepaliMoney.fromRupees(1000).multiply(1.13);
/// m.rupees;     // 1130.0
/// m.formatNPR(); // 'Rs. 1,130.00'
/// ```
class NepaliMoney implements Comparable<NepaliMoney> {
  /// Underlying signed paisa (BigInt).
  final BigInt paisa;

  const NepaliMoney._(this.paisa);

  // ─── Factories ───

  /// Construct from a rupee amount (num). Lossy for huge values.
  factory NepaliMoney.fromRupees(num rupee) =>
      NepaliMoney._(rupeeToPaisa(rupee));

  /// Construct from integer paisa (BigInt, int, or an integral number).
  ///
  /// Non-integer amounts are rejected — paisa is the smallest unit this
  /// class can represent.
  factory NepaliMoney.fromPaisa(Object paisa) {
    if (paisa is BigInt) return NepaliMoney._(paisa);
    if (paisa is int) return NepaliMoney._(BigInt.from(paisa));
    if (paisa is num) {
      if (paisa != paisa.roundToDouble()) {
        throw RangeError(
          'fromPaisa: expected an integer number of paisa, got $paisa',
        );
      }
      return NepaliMoney._(BigInt.from(paisa));
    }
    throw ArgumentError(
      'fromPaisa: expected BigInt, int, or an integral number, '
      'got ${paisa.runtimeType}',
    );
  }

  /// Construct by parsing a formatted string (`'Rs. 1,234.56'`,
  /// `'रु. १२३४'`).
  factory NepaliMoney.parse(String s) => NepaliMoney._(parseAmount(s).paisa);

  /// Zero instance.
  static NepaliMoney zero() => NepaliMoney._(BigInt.zero);

  // ─── Accessors ───

  /// Floating-point rupee value (lossy for very large amounts).
  double get rupees => paisaToRupee(paisa);

  /// True if the underlying paisa is negative.
  bool get negative => paisa.isNegative;

  /// True if exactly zero.
  bool get isZero => paisa == BigInt.zero;

  /// Structured `RupeePaisa` split.
  ///
  /// The split is computed from the underlying paisa, so no precision is
  /// lost on the way through a floating-point rupee value.
  RupeePaisa split() {
    final negative = paisa.isNegative;
    final abs = negative ? -paisa : paisa;
    return RupeePaisa(
      abs ~/ BigInt.from(100),
      (abs % BigInt.from(100)).toInt(),
      negative,
    );
  }

  // ─── Arithmetic (immutable) ───

  /// Add [other] (a [NepaliMoney] or a rupee [num]).
  NepaliMoney add(Object other) {
    final o = _otherPaisa(other, 'add');
    return NepaliMoney._(paisa + o);
  }

  /// Subtract [other] (a [NepaliMoney] or a rupee [num]).
  NepaliMoney subtract(Object other) {
    final o = _otherPaisa(other, 'subtract');
    return NepaliMoney._(paisa - o);
  }

  /// Multiply by a scalar [factor]; result rounds to paisa.
  ///
  /// The multiplication runs in paisa space with exact BigInt maths, so
  /// large amounts keep every paisa instead of drifting through a float.
  NepaliMoney multiply(num factor) {
    if (!factor.isFinite) {
      throw RangeError('multiply: non-finite factor');
    }
    final ratio = toDecimalRatio(factor);
    return NepaliMoney._(
      roundRationalToInt(
        paisa * ratio.numerator,
        ratio.denominator,
        RoundingMode.halfUp,
      ),
    );
  }

  /// Divide by a scalar [divisor]; result rounds to paisa.
  ///
  /// Exact BigInt division in paisa space, rounded half-up to the paisa.
  NepaliMoney divide(num divisor) {
    if (!divisor.isFinite || divisor == 0) {
      throw RangeError('divide: invalid divisor $divisor');
    }
    final ratio = toDecimalRatio(divisor);
    return NepaliMoney._(
      roundRationalToInt(
        paisa * ratio.denominator,
        ratio.numerator,
        RoundingMode.halfUp,
      ),
    );
  }

  /// Negate.
  NepaliMoney negate() => NepaliMoney._(-paisa);

  /// Absolute value.
  NepaliMoney abs() => NepaliMoney._(paisa.isNegative ? -paisa : paisa);

  /// Split into [n] equal parts using penny-rounding (no rupee lost).
  List<NepaliMoney> allocate(int n) {
    if (n <= 0) {
      throw RangeError('allocate: n must be a positive integer, got $n');
    }
    final negative = paisa.isNegative;
    final absPaisa = negative ? -paisa : paisa;
    final bn = BigInt.from(n);
    final base = absPaisa ~/ bn;
    final remainder = (absPaisa % bn).toInt();
    final out = <NepaliMoney>[];
    for (var i = 0; i < n; i++) {
      final extra = i < remainder ? BigInt.one : BigInt.zero;
      final part = base + extra;
      out.add(NepaliMoney._(negative ? -part : part));
    }
    return out;
  }

  BigInt _otherPaisa(Object other, String fn) {
    if (other is NepaliMoney) return other.paisa;
    if (other is num) return rupeeToPaisa(other);
    throw ArgumentError(
      '$fn: expected NepaliMoney or num, got ${other.runtimeType}',
    );
  }

  // ─── Operators (Dart ergonomics) ───

  /// `a + b` — see [add].
  NepaliMoney operator +(Object other) => add(other);

  /// `a - b` — see [subtract].
  NepaliMoney operator -(Object other) => subtract(other);

  /// `-a` — see [negate].
  NepaliMoney operator -() => negate();

  // ─── Comparison ───

  /// True if both amounts hold the same paisa.
  bool equals(NepaliMoney other) => paisa == other.paisa;

  /// True if this amount is strictly greater than [other].
  bool greaterThan(NepaliMoney other) => paisa > other.paisa;

  /// True if this amount is strictly less than [other].
  bool lessThan(NepaliMoney other) => paisa < other.paisa;

  /// `-1`, `0`, or `1` like a classic comparator.
  int compare(NepaliMoney other) {
    if (paisa < other.paisa) return -1;
    if (paisa > other.paisa) return 1;
    return 0;
  }

  @override
  int compareTo(NepaliMoney other) => compare(other);

  @override
  bool operator ==(Object other) =>
      other is NepaliMoney && other.paisa == paisa;

  @override
  int get hashCode => paisa.hashCode;

  // ─── Formatting ───

  /// Standard NPR format — see [formatNPR].
  String formatNPR({
    String symbol = 'Rs.',
    int precision = 2,
    RoundingMode rounding = RoundingMode.halfUp,
    NprSymbolPosition symbolPosition = NprSymbolPosition.prefix,
    String symbolSpacing = ' ',
    String? separator,
    String? decimal,
  }) => fx.formatNPR(
    rupees,
    symbol: symbol,
    precision: precision,
    rounding: rounding,
    symbolPosition: symbolPosition,
    symbolSpacing: symbolSpacing,
    separator: separator,
    decimal: decimal,
  );

  /// Devanagari NPR format — see [formatNPRDevanagari].
  String formatNPRDevanagari({
    String symbol = 'रु.',
    int precision = 2,
    RoundingMode rounding = RoundingMode.halfUp,
    NprSymbolPosition symbolPosition = NprSymbolPosition.prefix,
    String symbolSpacing = ' ',
    String? separator,
    String? decimal,
  }) => fx.formatNPRDevanagari(
    rupees,
    symbol: symbol,
    precision: precision,
    rounding: rounding,
    symbolPosition: symbolPosition,
    symbolSpacing: symbolSpacing,
    separator: separator,
    decimal: decimal,
  );

  /// Accounting format — see [formatNPRAccounting].
  String formatNPRAccounting({
    String symbol = 'Rs.',
    int precision = 2,
    RoundingMode rounding = RoundingMode.halfUp,
    NprSymbolPosition symbolPosition = NprSymbolPosition.prefix,
    String symbolSpacing = ' ',
    String? separator,
    String? decimal,
  }) => fx.formatNPRAccounting(
    rupees,
    symbol: symbol,
    precision: precision,
    rounding: rounding,
    symbolPosition: symbolPosition,
    symbolSpacing: symbolSpacing,
    separator: separator,
    decimal: decimal,
  );

  /// Compact format — see [fx.formatNPRCompact].
  String formatCompact({
    String symbol = 'Rs.',
    String symbolSpacing = ' ',
    NprSymbolPosition symbolPosition = NprSymbolPosition.prefix,
    bool devanagari = false,
    int precision = 1,
  }) => fx.formatNPRCompact(
    rupees,
    symbol: symbol,
    symbolSpacing: symbolSpacing,
    symbolPosition: symbolPosition,
    devanagari: devanagari,
    precision: precision,
  );

  /// Full Nepali currency words (`'… रुपैयाँ … पैसा मात्र'`).
  String toNepaliWords() => toNepaliCurrencyWords(rupees);

  /// Full English currency words (`'… rupees … paisa only'`).
  String toEnglishWords() => toEnglishCurrencyWordsNepaliSystem(rupees);

  /// Convenience: short formatted string (default [formatNPR]).
  @override
  String toString() => formatNPR();

  /// `jsonEncode` support — emits canonical decimal string (`'1234.56'`).
  String toJson() {
    final sign = paisa.isNegative ? '-' : '';
    final abs = paisa.isNegative ? -paisa : paisa;
    final rupee = abs ~/ BigInt.from(100);
    final paisaPart = abs % BigInt.from(100);
    return '$sign$rupee.${paisaPart.toString().padLeft(2, '0')}';
  }
}
