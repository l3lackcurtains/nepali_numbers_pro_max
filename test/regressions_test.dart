// Regression tests ported from the TypeScript sibling package
// (`nepali-numbers-pro-max` → `test/regressions.test.ts`).
//
// Every expected value below was taken verbatim from the TypeScript
// implementation, so both libraries must produce identical results.
import 'package:nepali_numbers_pro_max/nepali_numbers_pro_max.dart';
import 'package:test/test.dart';

void main() {
  // ─── decimal-exact rounding ───
  group('regression: decimal-exact rounding', () {
    test('does not lose the last digit to binary drift', () {
      // 1.005 is stored as 1.00499999999999989… — naive round(x * 100)
      // turned it into 1.00.
      expect(roundPaisa(1.005), 1.01);
      expect(roundPaisa(-1.005), -1.01);
      expect(roundPaisa(0.145), 0.15);
      expect(roundPaisa(1.015), 1.02);
      expect(roundPaisa(2.675), 2.68);
    });

    test('keeps rupeeToPaisa in sync with parseAmount', () {
      expect(rupeeToPaisa(1.005), BigInt.from(101));
      expect(rupeeToPaisa(0.145), BigInt.from(15));
      expect(rupeeToPaisa(1.015), BigInt.from(102));
      expect(rupeeToPaisa(1.005), parseAmount('1.005').paisa);
      expect(rupeeToPaisa(0.145), parseAmount('0.145').paisa);
    });

    test('formats exactly what the parser reads back', () {
      expect(formatNPR(1.005), 'Rs. 1.01');
      expect(parseAmount(formatNPR(1.005)).paisa, BigInt.from(101));
      expect(parseAmount(formatNPR(0.145)).paisa, BigInt.from(15));
    });

    test('keeps banker\'s rounding on exact ties', () {
      expect(roundPaisa(123.455, RoundingMode.halfEven), 123.46);
      expect(roundPaisa(0.125, RoundingMode.halfEven), 0.12);
      expect(roundPaisa(0.135, RoundingMode.halfEven), 0.14);
    });

    test('rounds negative values in every mode', () {
      expect(roundPaisa(-2.5, RoundingMode.halfUp, 0), -3);
      expect(roundPaisa(-2.5, RoundingMode.halfDown, 0), -2);
      expect(roundPaisa(-2.5, RoundingMode.halfEven, 0), -2);
      expect(roundPaisa(-1.5, RoundingMode.ceil, 0), -1);
      expect(roundPaisa(-1.5, RoundingMode.floor, 0), -2);
      expect(roundPaisa(-1.5, RoundingMode.trunc, 0), -1);
    });

    test('rejects a bad precision', () {
      expect(() => roundPaisa(1, RoundingMode.halfUp, -1), throwsRangeError);
      expect(() => formatNPR(1, precision: -1), throwsRangeError);
    });

    test('lets the sign follow the rounded magnitude', () {
      // -0.001 rounds to zero, so the result carries no sign at all.
      expect(roundPaisa(-0.001), 0.0);
      expect(formatNPR(-0.001), 'Rs. 0.00');
    });
  });

  // ─── money arithmetic is exact ───
  group('regression: money arithmetic is exact', () {
    test('multiplies in paisa space (no float drift)', () {
      // 1.13 × 0.5 = 0.565 rupees = 56.5 paisa → 57 paisa, half-up.
      expect(NepaliMoney.fromRupees(1.13).multiply(0.5).paisa, BigInt.from(57));
      expect(
        NepaliMoney.fromRupees(733324649977.33).multiply(1.5).paisa,
        BigInt.parse('109998697496600'),
      );
    });

    test('divides in paisa space', () {
      expect(NepaliMoney.fromRupees(100).divide(3).paisa, BigInt.from(3333));
      expect(() => NepaliMoney.fromRupees(100).divide(0), throwsRangeError);
    });

    test('keeps every paisa for huge amounts', () {
      expect(
        NepaliMoney.fromRupees(1e14).multiply(1.13).paisa,
        BigInt.parse('11300000000000000'),
      );
    });

    test('agrees with the functional helpers', () {
      expect(multiplyAmount(1.13, 1.5), 1.7);
      expect(NepaliMoney.fromRupees(1.13).multiply(1.5).rupees, 1.7);
      expect(divideAmount(100, 3), 33.33);
      expect(NepaliMoney.fromRupees(100).divide(3).rupees, 33.33);
    });

    test('allocates negative amounts without losing a paisa', () {
      expect(
        NepaliMoney.fromRupees(-10).allocate(3).map((p) => p.paisa).toList(),
        [BigInt.from(-334), BigInt.from(-333), BigInt.from(-333)],
      );
    });

    test('splits a money object without going through a float', () {
      expect(
        NepaliMoney.fromPaisa(BigInt.from(123456)).split(),
        RupeePaisa(BigInt.from(1234), 56, false),
      );
    });

    test('rejects a non-integer paisa number', () {
      expect(() => NepaliMoney.fromPaisa(1.5), throwsRangeError);
    });
  });

  // ─── words ───
  group('regression: words', () {
    test('rejects values beyond the scale ladder with a clear error', () {
      final beyond = BigInt.parse('1000000000000000000000');
      expect(() => toNepaliWords(beyond), throwsRangeError);
      expect(() => toEnglishWordsNepaliSystem(beyond), throwsRangeError);
      expect(
        toNepaliWords(BigInt.parse('999999999999999999999')),
        contains('महाशंख'),
      );
    });

    test('parses the common \'सौ\' spelling of hundred', () {
      expect(parseNepaliWords('एक सौ पच्चीस'), BigInt.from(125));
      expect(parseNepaliWords('एक सय पच्चीस'), BigInt.from(125));
    });

    test('parses the common \'खरब\' spelling of kharab', () {
      expect(parseNepaliWords('एक खरब'), BigInt.parse('100000000000'));
      expect(parseNepaliWords('एक खर्ब'), BigInt.parse('100000000000'));
    });

    test('reads currency text at whole-rupee granularity', () {
      expect(
        parseNepaliWords('एक हजार रुपैयाँ पच्चीस पैसा मात्र'),
        BigInt.from(1000),
      );
      expect(
        parseNepaliWords('दुई सय रुपैयाँ पचास पैसा मात्र'),
        BigInt.from(200),
      );
      expect(
        parseEnglishWordsNepaliSystem(
          'one thousand rupees twenty-five paisa only',
        ),
        BigInt.from(1000),
      );
    });

    test('still splits currency text into rupee and paisa', () {
      expect(
        parseNepaliCurrencyWords('एक हजार रुपैयाँ पच्चीस पैसा मात्र'),
        RupeePaisa(BigInt.from(1000), 25, false),
      );
      expect(
        parseEnglishCurrencyWordsNepaliSystem(
          'one thousand rupees twenty-five paisa only',
        ),
        RupeePaisa(BigInt.from(1000), 25, false),
      );
    });

    test('rejects paisa outside 0-99', () {
      expect(
        () => parseNepaliCurrencyWords('एक सय पचास पैसा'),
        throwsRangeError,
      );
    });

    test('reports invalid input with a clear error', () {
      expect(() => parseNepaliWords('abc'), throwsFormatException);
      expect(() => toNepaliWords('1,234'), throwsArgumentError);
      expect(() => toNepaliWords(''), throwsArgumentError);
    });
  });

  // ─── grouping ───
  group('regression: grouping', () {
    test('expands exponent notation', () {
      expect(groupNepali(1e21), '1,00,00,00,00,00,00,00,00,00,000');
      expect(groupNepali('1e21'), '1,00,00,00,00,00,00,00,00,00,000');
      expect(groupNepali(-1e21), '-1,00,00,00,00,00,00,00,00,00,000');
      expect(groupNepali('-1e21'), '-1,00,00,00,00,00,00,00,00,00,000');
      expect(groupWestern(1e21), '1,000,000,000,000,000,000,000');
      expect(groupNepali(1e-7), '0.0000001');
    });

    test('accepts pre-grouped strings', () {
      expect(groupNepali('1,23,456'), '1,23,456');
      expect(groupNepali('123456'), '1,23,456');
      expect(groupNepali('1,234'), '1,234');
    });

    test('rejects non-numeric strings', () {
      expect(() => groupNepali('abc'), throwsArgumentError);
      expect(() => groupNepali(''), throwsArgumentError);
    });

    test('groups Devanagari digits too', () {
      expect(groupNepali('१२३४५६७८'), '१,२३,४५,६७८');
    });
  });

  // ─── parsing amounts ───
  group('regression: parsing amounts', () {
    test('keeps the sign of \'(-100)\'', () {
      expect(parseAmount('(-100)').negative, isTrue);
      expect(parseAmount('(-100)').paisa, BigInt.from(-10000));
      expect(parseAmount('(100)').negative, isTrue);
      expect(parseAmount('-100').negative, isTrue);
    });

    test('does not strip letters out of words', () {
      expect(stripNprSymbol('Bars'), 'Bars');
      expect(stripNprSymbol('first'), 'first');
      expect(stripNprSymbol('रुपैयाँ 100'), 'रुपैयाँ 100');
      expect(stripNprSymbol('Rs. 100'), '100');
      expect(stripNprSymbol('₨100'), '100');
      expect(stripNprSymbol('NPR 100'), '100');
      expect(stripNprSymbol('रु. १००'), '१००');
    });
  });

  // ─── ordinals ───
  group('regression: ordinals', () {
    test('contracts \'र\' + \'औँ\' into \'रौँ\'', () {
      expect(toNepaliOrdinal(11), 'एघारौँ');
      expect(toNepaliOrdinal(12), 'बाह्रौँ');
      expect(toNepaliOrdinal(21), 'एक्काइसऔँ');
      expect(toNepaliOrdinal(1000), 'एक हजारौँ');
    });
  });

  // ─── compact, fractions and percentages ───
  group('regression: compact, fractions and percentages', () {
    test('has a long form for thousands', () {
      expect(formatCompactEnglish(1234, long: true), '1.2 thousand');
      expect(formatCompactEnglish(1234), '1.2K');
    });

    test('reduces fractions before looking up the common forms', () {
      expect(fractionToNepaliWords(2, 4), 'आधा');
      expect(fractionToEnglishWords(4, 8), 'half');
      expect(fractionToNepaliWords(7, 9), 'सात भाग नौ');
    });

    test('speaks percentages written in exponent notation', () {
      expect(() => percentToNepaliWords(1e-7), returnsNormally);
      expect(percentToEnglishWords(1e-7), contains('point'));
      expect(
        percentToNepaliWords(1e-7),
        'शून्य दशमलव शून्य शून्य शून्य शून्य शून्य शून्य एक प्रतिशत',
      );
    });

    test('keeps the negative sign of a percentage', () {
      expect(percentToNepaliWords(-25.5), contains('ऋणात्मक'));
      expect(percentToEnglishWords(-25.5), contains('negative'));
    });

    test('keeps the negative sign of a decimal fraction', () {
      expect(decimalToNepaliFraction(-0.5), 'ऋणात्मक आधा');
      expect(decimalToNepaliFraction(0.5), 'आधा');
    });
  });

  // ─── currency formatting ───
  group('regression: currency formatting', () {
    test('does not fall back to exponent notation for huge amounts', () {
      expect(formatNPR(1e21), 'Rs. 1,00,00,00,00,00,00,00,00,00,000.00');
      expect(formatNPR(-1e21), '-Rs. 1,00,00,00,00,00,00,00,00,00,000.00');
    });

    test(
      'honours the symbol position and Devanagari flag of the compact form',
      () {
        expect(
          formatNPRCompact(150000, symbolPosition: NprSymbolPosition.suffix),
          '1.5L Rs.',
        );
        expect(formatNPRCompact(150000, devanagari: true), 'Rs. १.५L');
      },
    );
  });
}
