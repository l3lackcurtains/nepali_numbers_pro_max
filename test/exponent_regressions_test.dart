// Regression tests ported from the TypeScript sibling package
// (`nepali-numbers-pro-max` → `test/exponent-regressions.test.ts`).
import 'package:nepali_numbers_pro_max/nepali_numbers_pro_max.dart';
import 'package:test/test.dart';

void main() {
  group('regression: exponent notation with omitted mantissa digits', () {
    test('expands a leading-dot mantissa', () {
      expect(groupNepali('.5e2'), '50');
      expect(groupWestern('.5e2'), '50');
    });

    test('expands a trailing-dot mantissa', () {
      expect(groupNepali('1.e2'), '100');
      expect(groupNepali('-1.e2'), '-100');
      expect(groupNepali('+1.e2'), '100');
    });

    test('expands negative exponents', () {
      expect(groupNepali('1e-2'), '0.01');
      expect(groupNepali('.5e-2'), '0.005');
    });

    test('keeps generated zeros in the mantissa script', () {
      expect(groupNepali('१.५e२'), '१५०');
    });

    test('rejects a mantissa with no digits', () {
      expect(() => groupNepali('.e2'), throwsArgumentError);
    });
  });
}
