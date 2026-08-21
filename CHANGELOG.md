# Changelog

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
