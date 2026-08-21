/// Shared types used across the package.
library;

/// A scale entry on the Indian/Nepali number ladder.
class NepaliScale {
  /// Power of ten (e.g., 5 for लाख).
  final int power;

  /// Romanized name (e.g., "lakh").
  final String nameEn;

  /// Devanagari name (e.g., "लाख").
  final String nameNe;

  const NepaliScale(this.power, this.nameEn, this.nameNe);

  @override
  String toString() => 'NepaliScale($power, $nameEn, $nameNe)';
}

/// A money amount split into integer rupees and integer paisa (0–99).
class RupeePaisa {
  /// Whole-rupee part (always non-negative).
  final BigInt rupee;

  /// Paisa part, always 0–99.
  final int paisa;

  /// Whether the original amount was negative.
  final bool negative;

  const RupeePaisa(this.rupee, this.paisa, this.negative);

  @override
  bool operator ==(Object other) =>
      other is RupeePaisa &&
      other.rupee == rupee &&
      other.paisa == paisa &&
      other.negative == negative;

  @override
  int get hashCode => Object.hash(rupee, paisa, negative);

  @override
  String toString() =>
      'RupeePaisa(rupee: $rupee, paisa: $paisa, negative: $negative)';
}

/// Parser output for [parseAmount].
class ParsedAmount {
  /// Total in paisa (signed BigInt — rupees × 100 + paisa).
  final BigInt paisa;

  /// Convenience floating-point rupee value (lossy for huge numbers).
  final double value;

  /// Original raw input.
  final String raw;

  /// Whether the value was negative.
  final bool negative;

  const ParsedAmount(this.paisa, this.value, this.raw, this.negative);

  @override
  bool operator ==(Object other) =>
      other is ParsedAmount &&
      other.paisa == paisa &&
      other.value == value &&
      other.raw == raw &&
      other.negative == negative;

  @override
  int get hashCode => Object.hash(paisa, value, raw, negative);

  @override
  String toString() =>
      'ParsedAmount(paisa: $paisa, value: $value, negative: $negative)';
}

/// A word entry in the common Nepali fractions lookup table.
class NepaliFractionWord {
  /// Numerator.
  final int num;

  /// Denominator.
  final int den;

  /// Curated Devanagari word (e.g., "आधा").
  final String word;

  const NepaliFractionWord(this.num, this.den, this.word);
}

/// Rounding mode for paisa-level rounding.
enum RoundingMode {
  /// .5 rounds away from zero (default; the Nepali invoice convention).
  halfUp,

  /// .5 rounds to the even neighbour (banker's rounding).
  halfEven,

  /// .5 rounds toward zero.
  halfDown,

  /// Always rounds toward +∞.
  ceil,

  /// Always rounds toward −∞.
  floor,

  /// Always rounds toward zero.
  trunc,
}

/// Detected script of a numeric input string.
enum DigitScript {
  /// Only ASCII digits (0–9) present.
  ascii,

  /// Only Devanagari digits (०–९) present.
  devanagari,

  /// Both kinds present.
  mixed,

  /// No digits at all.
  none,
}

/// Where the currency symbol sits relative to the number.
enum NprSymbolPosition {
  /// `Rs. 1,234.56` (default).
  prefix,

  /// `1,234.56 Rs.`
  suffix,
}
