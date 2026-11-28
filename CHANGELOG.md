# Changelog

## 2.0.0

> **Major release.** Money arithmetic is now decimal-exact, so results can differ by one paisa from the previous binary-float behaviour — the new results are the correct ones. Read the *Changed (BREAKING)* list below before upgrading.

### Added
- **Exact-decimal core** (`lib/src/decimal.dart`, internal) — every money computation now runs on
  the **shortest round-trip decimal representation** of the input, so `1.005` rounds to `1.01`
  instead of the binary `1.00499999999999989…` → `1.00`. It mirrors the TypeScript sibling's
  `src/decimal.ts`.
- `test/regressions_test.dart` — 35 new tests, one per behaviour change, with the expected values
  taken verbatim from the TypeScript implementation.
- 146 tests in total (up from 111).

### Fixed
- **`roundPaisa` rounded the binary value** — `1.005 → 1.00`, `0.145 → 0.14`, `1.015 → 1.01`.
  It now rounds the decimal representation exactly: `1.01`, `0.15`, `1.02`.
- **`rupeeToPaisa` disagreed with `parseAmount`** (`1.005` → `100n` vs `101n`). Both now use the
  same decimal-exact path.
- **`multiplyAmount` / `divideAmount` did the maths in float rupee space** — now exact in paisa
  space: `multiplyAmount(1.13, 1.5)` → `1.7` (was `1.69`), `multiplyAmount(1.13, 0.5)` → `0.57`
  (was `0.56`).
- **`NepaliMoney.multiply` / `.divide` / `.split()`** were off by one paisa for ~2.3% of random
  inputs and lost paisa precision above 9e13. Now exact BigInt maths.
- **`formatNPR` re-rounded the binary value** and returned exponential notation for |x| ≥ 1e21
  (`"Rs. 99,99,99,99,99,99,99,98,68,928.00"`). Now `"Rs. 1,00,00,00,00,00,00,00,00,00,000.00"`.
- **`stripNprSymbol` stripped "Rs/NPR/रु" anywhere**, mangling words — `"Bars"` → `"Ba"`,
  `"first"` → `"fit"`, `"रुपैयाँ"` → `"पैयाँ"`. Now only standalone symbols are stripped.
- **`groupNepali` mangled exponent notation** (`groupNepali(1e21)` produced
  `"92,23,37,20,36,85,47,75,807"`). Now expanded correctly.
- **`groupNepali` produced double commas** for pre-grouped input (`"1,234"` → `"1,,234"`).
- **`groupNepali` passed non-numeric strings through unvalidated** (`"abc"` → `"abc"`). Now throws.
- **`parseAmount("(-100)")` parsed as positive 100** — the minus toggled the accounting-paren flag.
- **`parseNepaliWords` added the paisa to the rupee total** (`"… रुपैयाँ पच्चीस पैसा मात्र"` → `1025`
  instead of `1000`). `parseNepaliCurrencyWords` is the split API.
- **The common `"सौ"` spelling of hundred was rejected** (`FormatException`), as was `"खरब"` for
  `"खर्ब"`. Both are now accepted.
- **`parseNepaliCurrencyWords` accepted a paisa ≥ 100**, violating the documented 0–99 contract.
- **`toNepaliWords` crashed for values ≥ 10²¹** with an opaque `RangeError`. Now a clear
  `RangeError` naming the limit (10²¹ − 1).
- **`toNepaliOrdinal(11)` produced `"एघारऔँ"`** — a cardinal ending in र contracts to रौँ.
  Now `"एघारौँ"` (and `"बाह्रौँ"`, `"एक हजारौँ"`).
- **`formatCompactEnglish({ long: true })` used the short `"K"` suffix**, giving `"1.2K"` instead
  of `"1.2 thousand"`.
- **Fractions were not reduced** — `2/4` gave `"दुई भाग चार"` instead of `"आधा"`.
- **`decimalToNepaliFraction` never matched negative values** (`-0.5` → `null`).
- **Percent words crashed** for values whose string form has no `"."` (e.g. `1e-7`) —
  `RangeError: Only valid value is 0: 1`.
- **`formatNPRCompact` ignored** its own `devanagari` and `symbolPosition` options.
- **Invalid numeric strings** raised a raw `FormatException`; now a clear `ArgumentError`.

- **Grouping now expands exponent mantissas with an omitted integer or fraction part** — `groupNepali('.5e2')` → `'50'` (was `'.5e2'`), `groupNepali('1.e2')` → `'100'`. Generated zeros now follow the mantissa's script (`'१.५e२'` → `'१५०'`).

### Changed (BREAKING)
- `roundPaisa`, `rupeeToPaisa`, `multiplyAmount`, `divideAmount`, `NepaliMoney.multiply` /
  `.divide` / `.split()` now use decimal-exact arithmetic — results can differ by one paisa from
  the previous binary-float behaviour (the new results are the correct ones).
- `stripNprSymbol` no longer strips symbol-like substrings inside words.
- `groupNepali` throws an `ArgumentError` for non-numeric strings and no longer produces double
  commas.
- `parseNepaliWords` returns only the rupee part for currency text.
- `parseNepaliCurrencyWords` throws a `RangeError` for a paisa part ≥ 100.
- `toNepaliWords` throws a `RangeError` above 10²¹ − 1.
- `toNepaliOrdinal(11)` is now `"एघारौँ"`.
- `formatCompactEnglish` with `long: true` now uses the long suffix.
- `decimalToNepaliFraction` now returns a value (prefixed `"ऋणात्मक"`) for negative inputs.
- `NepaliMoney.fromPaisa` rejects a non-integer with a clear `RangeError`.

> **Error classes:** the TypeScript sibling throws `TypeError` for bad arguments. Dart has no
> `TypeError`, so this port uses `ArgumentError` (bad argument) and `FormatException` (unparsable
> token) with **identical message text**; `RangeError` cases map 1:1.

### Tooling
- SDK constraint raised to `>=3.8.0 <4.0.0` (the previous `>=3.0.0` was never satisfiable in
  practice — the resolved `test` package already required Dart ≥ 3.11).
- `lints` 3.0.0 → 6.1.0; `test` → 1.33.0.
- `analysis_options.yaml` now enables `package:lints/recommended.yaml` plus `strict-casts`,
  `strict-inference`, `strict-raw-types` and extra lints. `flutter analyze` is clean.
- GitHub Actions CI workflow (`pub get` → `dart format` check → `analyze` → `test`).
- Version 1.0.0 → 1.1.0.

## 1.0.0

- Initial release: Dart port of nepali-numbers-pro-max (TypeScript).
- Devanagari ↔ ASCII digit conversion (`toDevanagariDigits`, `toAsciiDigits`, `detectScript`).
- Indian-style 3-2-2-2 grouping (`groupNepali`, `groupNepaliDevanagari`, `groupWestern`).
- NPR currency formatting (`formatNPR`, `formatNPRDevanagari`, `formatNPRAccounting`, `formatNPRCompact`).
- Number → words in Nepali & English Indian-system (`toNepaliWords`, `toEnglishWordsNepaliSystem`).
- Currency words incl. cheque styles (`toNepaliCurrencyWords…`, `toChequeStyleEnglish`).
- Words → number parsing (`parseNepaliWords`, `parseEnglishWordsNepaliSystem`, `parseNepaliCurrencyWords`).
- String amount parsing (`parseAmount`, `safeParseAmount`, `canonicalizeAmount`).
- Paisa-safe BigInt arithmetic (`addAmount`, `splitAmount`, `roundPaisa`, …).
- Immutable `NepaliMoney` class with chaining, allocation, and operators.
- Ordinals, fractions, percentages, and compact formatting.
