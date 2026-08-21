import 'package:nepali_numbers_pro_max/nepali_numbers_pro_max.dart';
import 'package:test/test.dart';

void main() {
  // ─── 1. Digit conversion ───
  group('digit conversion', () {
    test('converts ASCII to Devanagari', () {
      expect(toDevanagariDigits('1234567890'), '१२३४५६७८९०');
      expect(toDevanagariDigits('Rs. 1,234.56'), 'Rs. १,२३४.५६');
      expect(toDevanagariDigits(2024), '२०२४');
    });

    test('converts Devanagari to ASCII', () {
      expect(toAsciiDigits('१२३४५६७८९०'), '1234567890');
      expect(toAsciiDigits('रु. १,२३४.५६'), 'रु. 1,234.56');
    });

    test('preserves non-digit characters', () {
      expect(toDevanagariDigits('hello 1 world 2'), 'hello १ world २');
      expect(toAsciiDigits('नमस्ते १ संसार २'), 'नमस्ते 1 संसार 2');
    });

    test('converts single chars', () {
      expect(toDevanagariChar('0'), '०');
      expect(toAsciiChar('९'), '9');
    });

    test('throws on invalid single chars', () {
      expect(() => toDevanagariChar('a'), throwsArgumentError);
      expect(() => toAsciiChar('क'), throwsArgumentError);
    });

    test('detects script', () {
      expect(detectScript('1234'), DigitScript.ascii);
      expect(detectScript('१२३४'), DigitScript.devanagari);
      expect(detectScript('12३४'), DigitScript.mixed);
      expect(detectScript('hello'), DigitScript.none);
      expect(detectScript(''), DigitScript.none);
    });

    test('normalizes digits', () {
      expect(normalizeDigits('12३४', toDevanagari: false), '1234');
      expect(normalizeDigits('12३४'), '१२३४');
    });

    test('validates digit-only strings', () {
      expect(isAllAsciiDigits('1234'), isTrue);
      expect(isAllAsciiDigits('12.3'), isFalse);
      expect(isAllAsciiDigits(''), isFalse);
      expect(isAllDevanagariDigits('१२३४'), isTrue);
      expect(isAllDevanagariDigits('१२.३'), isFalse);
    });
  });

  // ─── 2. Grouping ───
  group('grouping', () {
    test('groups Indian-style 3-2-2', () {
      expect(groupNepali(0), '0');
      expect(groupNepali(123), '123');
      expect(groupNepali(1234), '1,234');
      expect(groupNepali(12345), '12,345');
      expect(groupNepali(123456), '1,23,456');
      expect(groupNepali(1234567), '12,34,567');
      expect(groupNepali(12345678), '1,23,45,678');
      expect(groupNepali(123456789), '12,34,56,789');
      expect(groupNepali(1234567890), '1,23,45,67,890');
    });

    test('preserves decimals', () {
      expect(groupNepali(123456.789), '1,23,456.789');
      expect(groupNepali(0.5), '0.5');
    });

    test('handles negatives', () {
      expect(groupNepali(-12345), '-12,345');
      expect(groupNepali(-1234567), '-12,34,567');
    });

    test('handles BigInt', () {
      expect(
        groupNepali(BigInt.parse('123456789012345')),
        '12,34,56,78,90,12,345',
      );
    });

    test('uses custom separators', () {
      expect(groupNepali(123456, separator: ' '), '1 23 456');
      expect(groupNepali(123.45, decimal: ','), '123,45');
    });

    test('groups Western-style 3-3-3', () {
      expect(groupWestern(0), '0');
      expect(groupWestern(1234), '1,234');
      expect(groupWestern(12345678), '12,345,678');
      expect(groupWestern(1234567890), '1,234,567,890');
    });

    test('groups Devanagari', () {
      expect(groupNepaliDevanagari(12345678), '१,२३,४५,६७८');
      expect(groupNepaliDevanagari(0), '०');
    });

    test('compareGrouping returns both styles', () {
      final r = compareGrouping(12345678);
      expect(r.nepali, '1,23,45,678');
      expect(r.western, '12,345,678');
    });
  });

  // ─── 3. Rounding & paisa-safe arithmetic ───
  group('rounding', () {
    test('half-up', () {
      expect(roundPaisa(123.456), 123.46);
      expect(roundPaisa(123.444), 123.44);
      expect(roundPaisa(-123.455), -123.46);
    });

    test("half-even (banker's)", () {
      expect(roundPaisa(0.125, RoundingMode.halfEven), 0.12);
      expect(roundPaisa(0.135, RoundingMode.halfEven), 0.14);
    });

    test('ceil / floor / trunc', () {
      expect(roundPaisa(1.001, RoundingMode.ceil), 1.01);
      expect(roundPaisa(1.999, RoundingMode.floor), 1.99);
      expect(roundPaisa(1.999, RoundingMode.trunc), 1.99);
      expect(roundPaisa(-1.999, RoundingMode.trunc), -1.99);
    });

    test('custom precision', () {
      expect(roundPaisa(1.23456, RoundingMode.halfUp, 4), 1.2346);
      expect(roundPaisa(1.5, RoundingMode.halfUp, 0), 2);
    });

    test('roundToScale', () {
      expect(roundToScale(12345, 100), 12300);
      expect(roundToScale(12399, 1000), 12000);
    });
  });

  group('paisa conversion', () {
    test('rupee → paisa', () {
      expect(rupeeToPaisa(1.23), BigInt.from(123));
      expect(rupeeToPaisa(0), BigInt.zero);
      expect(rupeeToPaisa(-5.5), BigInt.from(-550));
    });

    test('paisa → rupee', () {
      expect(paisaToRupee(BigInt.from(123)), 1.23);
      expect(paisaToRupee(BigInt.zero), 0);
    });

    test('splitRupeePaisa', () {
      expect(
        splitRupeePaisa(1234.56),
        RupeePaisa(BigInt.from(1234), 56, false),
      );
      expect(splitRupeePaisa(-7.05), RupeePaisa(BigInt.from(7), 5, true));
    });
  });

  group('paisa-safe arithmetic', () {
    test('addAmount avoids FP drift', () {
      // 0.1 + 0.2 in plain double math = 0.30000000000000004
      expect(addAmount(0.1, 0.2), 0.3);
      expect(addAmount(1234.56, 100), 1334.56);
    });

    test('subtractAmount', () {
      expect(subtractAmount(1.0, 0.9), 0.1);
    });

    test('multiplyAmount rounds to paisa', () {
      expect(multiplyAmount(100, 1.13), 113);
      expect(multiplyAmount(123, 0.13), 15.99);
    });

    test('divideAmount rounds to paisa', () {
      expect(divideAmount(100, 3), 33.33);
    });

    test('splitAmount distributes remainder', () {
      final parts = splitAmount(10, 3);
      expect(parts, [3.34, 3.33, 3.33]);
      var sum = 0.0;
      for (final p in parts) {
        sum = addAmount(sum, p).toDouble();
      }
      expect(sum, 10);
    });
  });

  // ─── 4. Currency formatting ───
  group('formatNPR', () {
    test('formats common amounts', () {
      expect(formatNPR(1234567.89), 'Rs. 12,34,567.89');
      expect(formatNPR(0), 'Rs. 0.00');
      expect(formatNPR(1), 'Rs. 1.00');
      expect(formatNPR(1234), 'Rs. 1,234.00');
    });

    test('rounds to precision', () {
      expect(formatNPR(123.456), 'Rs. 123.46');
      expect(formatNPR(123.444), 'Rs. 123.44');
      expect(formatNPR(123.456, precision: 0), 'Rs. 123');
      expect(formatNPR(123.5, precision: 0), 'Rs. 124');
    });

    test('handles negatives', () {
      expect(formatNPR(-500), '-Rs. 500.00');
    });

    test('uses custom symbols', () {
      expect(formatNPR(100, symbol: 'NPR'), 'NPR 100.00');
      expect(formatNPR(100, symbol: '₨'), '₨ 100.00');
      expect(formatNPR(100, symbol: 'रु.'), 'रु. 100.00');
    });

    test('places symbol as suffix', () {
      expect(
        formatNPR(100, symbolPosition: NprSymbolPosition.suffix),
        '100.00 Rs.',
      );
    });

    test('renders Devanagari digits via flag', () {
      expect(formatNPR(1234567.89, devanagari: true), 'Rs. १२,३४,५६७.८९');
    });
  });

  group('formatNPRDevanagari', () {
    test('uses रु. and Devanagari digits by default', () {
      expect(formatNPRDevanagari(1234567.89), 'रु. १२,३४,५६७.८९');
      expect(formatNPRDevanagari(0), 'रु. ०.००');
    });
  });

  group('formatNPRAccounting', () {
    test('wraps negatives in parens', () {
      expect(formatNPRAccounting(-500), '(Rs. 500.00)');
      expect(formatNPRAccounting(500), 'Rs. 500.00');
    });
  });

  group('formatNPRCompact', () {
    test('formats lakh and crore', () {
      expect(formatNPRCompact(150000), 'Rs. 1.5L');
      expect(formatNPRCompact(25000000), 'Rs. 2.5Cr');
      expect(formatNPRCompact(1234), 'Rs. 1.2K');
    });
  });

  group('stripNprSymbol', () {
    test('removes various NPR markers', () {
      expect(stripNprSymbol('Rs. 100'), '100');
      expect(stripNprSymbol('रु. १००'), '१००');
      expect(stripNprSymbol('NPR 100'), '100');
      expect(stripNprSymbol('₨100'), '100');
    });
  });

  // ─── 5. Words generation ───
  group('toNepaliWords', () {
    test('zero', () {
      expect(toNepaliWords(0), 'शून्य');
    });

    test('ones', () {
      expect(toNepaliWords(1), 'एक');
      expect(toNepaliWords(7), 'सात');
      expect(toNepaliWords(9), 'नौ');
    });

    test('teens / twenties', () {
      expect(toNepaliWords(11), 'एघार');
      expect(toNepaliWords(20), 'बीस');
      expect(toNepaliWords(25), 'पच्चीस');
      expect(toNepaliWords(99), 'उनान्सय');
    });

    test('hundreds', () {
      expect(toNepaliWords(100), 'एक सय');
      expect(toNepaliWords(125), 'एक सय पच्चीस');
      expect(toNepaliWords(999), 'नौ सय उनान्सय');
    });

    test('thousands', () {
      expect(toNepaliWords(1000), 'एक हजार');
      expect(toNepaliWords(2125), 'दुई हजार एक सय पच्चीस');
      expect(toNepaliWords(99999), 'उनान्सय हजार नौ सय उनान्सय');
    });

    test('lakh & crore', () {
      expect(toNepaliWords(100000), 'एक लाख');
      expect(toNepaliWords(1250000), 'बाह्र लाख पचास हजार');
      expect(toNepaliWords(10000000), 'एक करोड');
      expect(toNepaliWords(12500000), 'एक करोड पच्चीस लाख');
    });

    test('arab and beyond', () {
      expect(toNepaliWords(1000000000), 'एक अर्ब');
      expect(toNepaliWords(100000000000), 'एक खर्ब');
    });

    test('negative', () {
      expect(toNepaliWords(-25), 'ऋणात्मक पच्चीस');
    });

    test('BigInt support', () {
      expect(
        toNepaliWords(BigInt.parse('100000000000000000000')),
        'दश महाशंख',
      );
    });
  });

  group('toEnglishWordsNepaliSystem', () {
    test('zero', () {
      expect(toEnglishWordsNepaliSystem(0), 'zero');
    });

    test('under 100', () {
      expect(toEnglishWordsNepaliSystem(11), 'eleven');
      expect(toEnglishWordsNepaliSystem(45), 'forty-five');
    });

    test('hundreds', () {
      expect(toEnglishWordsNepaliSystem(100), 'one hundred');
      expect(toEnglishWordsNepaliSystem(345), 'three hundred forty-five');
    });

    test('lakh & crore', () {
      expect(toEnglishWordsNepaliSystem(100000), 'one lakh');
      expect(
        toEnglishWordsNepaliSystem(12500000),
        'one crore twenty-five lakh',
      );
    });
  });

  group('toNepaliCurrencyWords', () {
    test('rupee + paisa with matra', () {
      expect(
        toNepaliCurrencyWords(1234.56),
        'एक हजार दुई सय चौँतीस रुपैयाँ छपन्न पैसा मात्र',
      );
    });

    test('integer rupees, no paisa', () {
      expect(toNepaliCurrencyWords(1000), 'एक हजार रुपैयाँ मात्र');
    });

    test('paisa-only fraction', () {
      expect(toNepaliCurrencyWords(0.25), 'शून्य रुपैयाँ पच्चीस पैसा मात्र');
    });

    test('variants', () {
      expect(
        toNepaliCurrencyWordsWithoutMatra(1234),
        'एक हजार दुई सय चौँतीस रुपैयाँ',
      );
      expect(
        toNepaliCurrencyWordsBare(1234.5),
        'एक हजार दुई सय चौँतीस पचास',
      );
    });

    test('negative', () {
      expect(
        toNepaliCurrencyWords(-100),
        'ऋणात्मक एक सय रुपैयाँ मात्र',
      );
    });
  });

  group('toEnglishCurrencyWordsNepaliSystem', () {
    test('rupee + paisa with only', () {
      expect(
        toEnglishCurrencyWordsNepaliSystem(1234.56),
        'one thousand two hundred thirty-four rupees fifty-six paisa only',
      );
    });

    test('bare variant', () {
      expect(toEnglishCurrencyWordsBare(100), 'one hundred');
    });
  });

  group('toChequeStyleEnglish', () {
    test('capitalizes for cheque', () {
      expect(
        toChequeStyleEnglish(1234.56),
        'One thousand two hundred thirty-four rupees fifty-six paisa Only',
      );
    });
  });

  group('toNepaliCurrencyWordsWithSymbol', () {
    test('default रु. prefix (cheque format)', () {
      expect(
        toNepaliCurrencyWordsWithSymbol(150000.50),
        'रु. एक लाख पचास हजार रुपैयाँ पचास पैसा मात्र',
      );
    });

    test('integer rupees with default symbol', () {
      expect(
        toNepaliCurrencyWordsWithSymbol(150000),
        'रु. एक लाख पचास हजार रुपैयाँ मात्र',
      );
    });

    test('custom symbol', () {
      expect(
        toNepaliCurrencyWordsWithSymbol(100, 'NPR'),
        'NPR एक सय रुपैयाँ मात्र',
      );
    });

    test('negative carries through after symbol', () {
      expect(
        toNepaliCurrencyWordsWithSymbol(-100),
        'रु. ऋणात्मक एक सय रुपैयाँ मात्र',
      );
    });
  });

  group('toEnglishCurrencyWordsWithSymbol', () {
    test('default Rs. prefix', () {
      expect(
        toEnglishCurrencyWordsWithSymbol(150000.50),
        'Rs. one lakh fifty thousand rupees fifty paisa only',
      );
    });

    test('custom symbol', () {
      expect(
        toEnglishCurrencyWordsWithSymbol(100, 'NPR'),
        'NPR one hundred rupees only',
      );
    });
  });

  // ─── 6. Parsing ───
  group('parseNepaliWords', () {
    test('parses simple numbers', () {
      expect(parseNepaliWords('शून्य'), BigInt.zero);
      expect(parseNepaliWords('एक'), BigInt.one);
      expect(parseNepaliWords('पच्चीस'), BigInt.from(25));
      expect(parseNepaliWords('एक सय पच्चीस'), BigInt.from(125));
      expect(parseNepaliWords('दुई हजार'), BigInt.from(2000));
      expect(parseNepaliWords('एक लाख'), BigInt.from(100000));
      expect(parseNepaliWords('एक करोड पच्चीस लाख'), BigInt.from(12500000));
    });

    test('round-trip with toNepaliWords', () {
      for (final n in [0, 1, 25, 125, 1000, 99999, 100000, 12345678]) {
        expect(parseNepaliWords(toNepaliWords(n)), BigInt.from(n));
      }
    });

    test('handles negatives', () {
      expect(parseNepaliWords('ऋणात्मक पच्चीस'), BigInt.from(-25));
    });

    test('handles connectors', () {
      expect(parseNepaliWords('दुई हजार र पच्चीस'), BigInt.from(2025));
    });

    test('throws on unknown tokens', () {
      expect(() => parseNepaliWords('xyz'), throwsFormatException);
    });
  });

  group('parseEnglishWordsNepaliSystem', () {
    test('parses lakh/crore words', () {
      expect(
        parseEnglishWordsNepaliSystem('one crore twenty-five lakh'),
        BigInt.from(12500000),
      );
      expect(parseEnglishWordsNepaliSystem('forty-five'), BigInt.from(45));
      expect(
        parseEnglishWordsNepaliSystem('one hundred and twenty-five'),
        BigInt.from(125),
      );
    });
  });

  group('parseNepaliCurrencyWords', () {
    test('splits rupee + paisa', () {
      expect(
        parseNepaliCurrencyWords('एक हजार रुपैयाँ पच्चीस पैसा मात्र'),
        RupeePaisa(BigInt.from(1000), 25, false),
      );
    });

    test('rupee only', () {
      expect(
        parseNepaliCurrencyWords('एक हजार रुपैयाँ'),
        RupeePaisa(BigInt.from(1000), 0, false),
      );
    });
  });

  group('parseEnglishCurrencyWordsNepaliSystem', () {
    test('splits rupee + paisa', () {
      expect(
        parseEnglishCurrencyWordsNepaliSystem(
          'one thousand rupees twenty-five paisa only',
        ),
        RupeePaisa(BigInt.from(1000), 25, false),
      );
    });
  });

  group('parseAmount', () {
    test('parses ASCII', () {
      final r = parseAmount('Rs. 1,234.56');
      expect(r.paisa, BigInt.from(123456));
      expect(r.value, closeTo(1234.56, 1e-9));
      expect(r.negative, isFalse);
    });

    test('parses Devanagari', () {
      final r = parseAmount('रु. १२,३४,५६७.८९');
      expect(r.paisa, BigInt.parse('123456789'));
      expect(r.value, closeTo(1234567.89, 1e-9));
    });

    test('parses negatives in parens', () {
      expect(parseAmount('(Rs. 100.00)').negative, isTrue);
      expect(parseAmount('(Rs. 100.00)').paisa, BigInt.from(-10000));
    });

    test('parses minus sign', () {
      expect(parseAmount('-100').paisa, BigInt.from(-10000));
    });

    test('rounds extra decimals', () {
      expect(parseAmount('1.234').paisa, BigInt.from(123)); // 1.23
      expect(parseAmount('1.235').paisa, BigInt.from(124)); // half-up → 1.24
      expect(parseAmount('1.999').paisa, BigInt.from(200)); // carry → 2.00
    });

    test('safeParseAmount returns null on invalid', () {
      expect(safeParseAmount('hello'), isNull);
      expect(safeParseAmount(''), isNull);
    });

    test('isValidAmount', () {
      expect(isValidAmount('Rs. 100'), isTrue);
      expect(isValidAmount('hello'), isFalse);
    });
  });

  group('canonicalizeAmount', () {
    test('normalizes various inputs', () {
      expect(canonicalizeAmount('Rs. 1,234.56'), '1234.56');
      expect(canonicalizeAmount('रु. १२,३४,५६७.८९'), '1234567.89');
      expect(canonicalizeAmount('(Rs. 100)'), '-100.00');
    });
  });

  // ─── 7. Ordinals / fractions / compact / percent ───
  group('ordinals', () {
    test('Nepali low', () {
      expect(toNepaliOrdinal(1), 'पहिलो');
      expect(toNepaliOrdinal(2), 'दोस्रो');
      expect(toNepaliOrdinal(3), 'तेस्रो');
      expect(toNepaliOrdinal(10), 'दशौँ');
    });

    test('Nepali high uses suffix', () {
      expect(toNepaliOrdinal(11), 'एघारऔँ');
    });

    test('English suffix', () {
      expect(toEnglishOrdinal(1), '1st');
      expect(toEnglishOrdinal(2), '2nd');
      expect(toEnglishOrdinal(3), '3rd');
      expect(toEnglishOrdinal(4), '4th');
      expect(toEnglishOrdinal(11), '11th');
      expect(toEnglishOrdinal(12), '12th');
      expect(toEnglishOrdinal(13), '13th');
      expect(toEnglishOrdinal(21), '21st');
      expect(toEnglishOrdinal(101), '101st');
      expect(toEnglishOrdinal(113), '113th');
    });

    test('rejects bad input', () {
      expect(() => toNepaliOrdinal(0), throwsRangeError);
      expect(() => toNepaliOrdinal(1.5), throwsRangeError);
    });
  });

  group('fractions', () {
    test('common Nepali fractions', () {
      expect(fractionToNepaliWords(1, 2), 'आधा');
      expect(fractionToNepaliWords(3, 4), 'तीन चौथाइ');
      expect(fractionToNepaliWords(1, 4), 'एक चौथाइ');
      expect(fractionToNepaliWords(2, 3), 'दुई तिहाइ');
    });

    test('uncommon fractions fall back', () {
      expect(fractionToNepaliWords(7, 9), 'सात भाग नौ');
    });

    test('English fractions', () {
      expect(fractionToEnglishWords(1, 2), 'half');
      expect(fractionToEnglishWords(3, 4), 'three quarters');
      expect(fractionToEnglishWords(7, 9), 'seven over nine');
    });

    test('decimalToNepaliFraction', () {
      expect(decimalToNepaliFraction(0.5), 'आधा');
      expect(decimalToNepaliFraction(0.75), 'तीन चौथाइ');
      expect(decimalToNepaliFraction(0.42), isNull);
    });
  });

  group('compact', () {
    test('English compact', () {
      expect(formatCompactEnglish(1234), '1.2K');
      expect(formatCompactEnglish(125000), '1.3L');
      expect(formatCompactEnglish(25000000), '2.5Cr');
      expect(formatCompactEnglish(1000000000), '1Ar');
    });

    test('English long form', () {
      expect(formatCompactEnglish(25000000, long: true), '2.5 crore');
    });

    test('Nepali compact', () {
      expect(formatCompactNepali(1234), '१.२ हजार');
      expect(formatCompactNepali(125000), '१.३ लाख');
      expect(formatCompactNepali(25000000), '२.५ करोड');
    });

    test('under-threshold values', () {
      expect(formatCompactEnglish(99), '99');
      expect(formatCompactNepali(99), '९९');
    });

    test('negatives', () {
      expect(formatCompactEnglish(-1234), '-1.2K');
    });
  });

  group('percentage', () {
    test('formatPercent', () {
      expect(formatPercent(25), '25%');
      expect(formatPercent(25.5, precision: 1), '25.5%');
    });

    test('formatPercentDevanagari', () {
      expect(formatPercentDevanagari(25), '२५%');
    });

    test('percentToNepaliWords', () {
      expect(percentToNepaliWords(25), 'पच्चीस प्रतिशत');
    });

    test('percentToEnglishWords', () {
      expect(percentToEnglishWords(25), 'twenty-five percent');
    });
  });

  // ─── 8. NepaliMoney ───
  group('NepaliMoney', () {
    test('constructs from rupees / paisa / parse', () {
      expect(NepaliMoney.fromRupees(1234.56).paisa, BigInt.from(123456));
      expect(NepaliMoney.fromPaisa(BigInt.from(123456)).rupees, 1234.56);
      expect(NepaliMoney.parse('Rs. 1,234.56').paisa, BigInt.from(123456));
    });

    test('zero, isZero, negative', () {
      expect(NepaliMoney.zero().isZero, isTrue);
      expect(NepaliMoney.fromRupees(-100).negative, isTrue);
    });

    test('paisa-safe arithmetic', () {
      final a = NepaliMoney.fromRupees(0.1);
      final b = NepaliMoney.fromRupees(0.2);
      expect(a.add(b).rupees, 0.3);
    });

    test('multiply / divide round to paisa', () {
      expect(NepaliMoney.fromRupees(100).multiply(1.13).rupees, 113);
      expect(NepaliMoney.fromRupees(100).divide(3).rupees, 33.33);
    });

    test('negate / abs', () {
      expect(NepaliMoney.fromRupees(50).negate().rupees, -50);
      expect(NepaliMoney.fromRupees(-50).abs().rupees, 50);
    });

    test('allocate distributes remainder', () {
      final parts = NepaliMoney.fromRupees(10).allocate(3);
      expect(parts.map((p) => p.rupees).toList(), [3.34, 3.33, 3.33]);
      var sum = 0.0;
      for (final p in parts) {
        sum = addAmount(sum, p.rupees).toDouble();
      }
      expect(sum, closeTo(10, 1e-9));
    });

    test('comparison', () {
      final a = NepaliMoney.fromRupees(100);
      final b = NepaliMoney.fromRupees(200);
      expect(a.equals(NepaliMoney.fromRupees(100)), isTrue);
      expect(a.lessThan(b), isTrue);
      expect(b.greaterThan(a), isTrue);
      expect(a.compare(b), -1);
      expect(b.compare(a), 1);
      expect(a.compare(NepaliMoney.fromRupees(100)), 0);
    });

    test('formatNPR / formatNPRDevanagari', () {
      final m = NepaliMoney.fromRupees(1234567.89);
      expect(m.formatNPR(), 'Rs. 12,34,567.89');
      expect(m.formatNPRDevanagari(), 'रु. १२,३४,५६७.८९');
    });

    test('formatNPRAccounting', () {
      expect(
        NepaliMoney.fromRupees(-500).formatNPRAccounting(),
        '(Rs. 500.00)',
      );
    });

    test('toNepaliWords / toEnglishWords', () {
      final m = NepaliMoney.fromRupees(1234.56);
      expect(m.toNepaliWords(), contains('रुपैयाँ'));
      expect(m.toEnglishWords(), contains('rupees'));
    });

    test('toString and toJson', () {
      final m = NepaliMoney.fromRupees(1234.56);
      expect(m.toString(), 'Rs. 1,234.56');
      expect(m.toJson(), '1234.56');
      expect(NepaliMoney.fromRupees(-50).toJson(), '-50.00');
    });
  });
}
