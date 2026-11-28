/// Constants: digit tables, scale ladder (लाख → महाशंख), and word lookups
/// for both Devanagari (Nepali) and Romanized (English) outputs.
///
/// The scale ladder uses the **Indian numbering system** which Nepali shares —
/// comma grouping is **3-2-2-2…** from the right (e.g. `1,23,45,67,890`).
///
/// Scales beyond कर्ब (kharab) are theoretical for everyday usage but supported
/// end-to-end by this library so calculations never silently truncate.

library;

import 'types.dart';

/// ASCII digits 0-9 → Devanagari digits ०-९ (U+0966 .. U+096F).
const List<String> kDevanagariDigits = [
  '०',
  '१',
  '२',
  '३',
  '४',
  '५',
  '६',
  '७',
  '८',
  '९',
];

/// ASCII digit characters as a string for fast `indexOf` checks.
const String kAsciiDigits = '0123456789';

/// Indian/Nepali scale ladder, in ascending power. Used for grouping & words.
const List<NepaliScale> kScales = [
  NepaliScale(3, 'thousand', 'हजार'),
  NepaliScale(5, 'lakh', 'लाख'),
  NepaliScale(7, 'crore', 'करोड'),
  NepaliScale(9, 'arab', 'अर्ब'),
  NepaliScale(11, 'kharab', 'खर्ब'),
  NepaliScale(13, 'neel', 'नील'),
  NepaliScale(15, 'padma', 'पद्म'),
  NepaliScale(17, 'shankh', 'शंख'),
  NepaliScale(19, 'mahashankh', 'महाशंख'),
];

/// Devanagari (Nepali) words for 0–99. Required because Nepali compounds for
/// 11–99 are mostly irregular and cannot be generated algorithmically.
///
/// Source: Wikipedia "Numbers in Nepali language" + Pahilo Pahar standard.
const List<String> kNepaliOnes = [
  'शून्य',
  'एक',
  'दुई',
  'तीन',
  'चार',
  'पाँच',
  'छ',
  'सात',
  'आठ',
  'नौ',
  'दश',
  'एघार',
  'बाह्र',
  'तेह्र',
  'चौध',
  'पन्ध्र',
  'सोह्र',
  'सत्र',
  'अठार',
  'उन्नाइस',
  'बीस',
  'एक्काइस',
  'बाइस',
  'तेइस',
  'चौबीस',
  'पच्चीस',
  'छब्बीस',
  'सत्ताइस',
  'अठ्ठाइस',
  'उनन्तिस',
  'तीस',
  'एकतीस',
  'बत्तीस',
  'तेत्तीस',
  'चौँतीस',
  'पैँतीस',
  'छत्तीस',
  'सैँतीस',
  'अठतीस',
  'उनन्चालीस',
  'चालीस',
  'एकचालीस',
  'बयालीस',
  'त्रिचालीस',
  'चवालीस',
  'पैँतालीस',
  'छयालीस',
  'सतचालीस',
  'अठचालीस',
  'उनन्चास',
  'पचास',
  'एकाउन्न',
  'बाउन्न',
  'त्रिपन्न',
  'चवन्न',
  'पचपन्न',
  'छपन्न',
  'सन्ताउन्न',
  'अन्ठाउन्न',
  'उनन्साठी',
  'साठी',
  'एकसट्ठी',
  'बैसट्ठी',
  'त्रिसट्ठी',
  'चौंसट्ठी',
  'पैंसट्ठी',
  'छैसट्ठी',
  'सतसट्ठी',
  'अठसट्ठी',
  'उनन्सत्तरी',
  'सत्तरी',
  'एकहत्तर',
  'बहत्तर',
  'त्रिहत्तर',
  'चौहत्तर',
  'पचहत्तर',
  'छहत्तर',
  'सतहत्तर',
  'अठहत्तर',
  'उनासी',
  'असी',
  'एकासी',
  'बयासी',
  'त्रियासी',
  'चौरासी',
  'पचासी',
  'छयासी',
  'सतासी',
  'अठासी',
  'उनान्नब्बे',
  'नब्बे',
  'एकानब्बे',
  'बयानब्बे',
  'त्रियानब्बे',
  'चौरानब्बे',
  'पन्चानब्बे',
  'छयानब्बे',
  'सन्तानब्बे',
  'अन्ठानब्बे',
  'उनान्सय',
];

/// English (Roman) ones 0–19.
const List<String> kEnglishOnes = [
  'zero',
  'one',
  'two',
  'three',
  'four',
  'five',
  'six',
  'seven',
  'eight',
  'nine',
  'ten',
  'eleven',
  'twelve',
  'thirteen',
  'fourteen',
  'fifteen',
  'sixteen',
  'seventeen',
  'eighteen',
  'nineteen',
];

/// English tens 20, 30, ... 90. Index 0–1 unused.
const List<String> kEnglishTens = [
  '',
  '',
  'twenty',
  'thirty',
  'forty',
  'fifty',
  'sixty',
  'seventy',
  'eighty',
  'ninety',
];

/// Devanagari hundred.
const String kNepaliHundred = 'सय';

/// "Rupee" word in Devanagari and English.
const String kRupeeWordNe = 'रुपैयाँ';
const String kRupeeWordEn = 'rupees';

/// "Paisa" word in Devanagari and English.
const String kPaisaWordNe = 'पैसा';
const String kPaisaWordEn = 'paisa';

/// "matra" / "only" suffix (cheque-style).
const String kMatraNe = 'मात्र';
const String kOnlyEn = 'only';

/// Negative prefix words.
const String kNegativeNe = 'ऋणात्मक';
const String kNegativeEn = 'negative';

/// Connector words used between scale segments when humanizing.
const String kAndNe = 'र';
const String kAndEn = 'and';

/// Devanagari ordinals for 1–10 (irregular). 11+ falls back to `<N>औँ`.
const List<String> kNepaliOrdinalsLow = [
  '', // 0 — undefined ordinal
  'पहिलो',
  'दोस्रो',
  'तेस्रो',
  'चौथो',
  'पाँचौँ',
  'छैटौँ',
  'सातौँ',
  'आठौँ',
  'नवौँ',
  'दशौँ',
];

/// Common Nepali fractions used by `fractionToNepaliWords` lookup.
const List<NepaliFractionWord> kNepaliFractionsTable = [
  NepaliFractionWord(1, 2, 'आधा'),
  NepaliFractionWord(1, 3, 'एक तिहाइ'),
  NepaliFractionWord(2, 3, 'दुई तिहाइ'),
  NepaliFractionWord(1, 4, 'एक चौथाइ'),
  NepaliFractionWord(3, 4, 'तीन चौथाइ'),
];
