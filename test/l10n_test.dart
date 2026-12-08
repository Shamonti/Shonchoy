import 'package:flutter_test/flutter_test.dart';
import 'package:shonchoy/data/repo.dart';
import 'package:shonchoy/l10n.dart';

void main() {
  test('parseTaka accepts Latin and Bangla digits, returns poisha', () {
    expect(parseTaka('1500'), 150000);
    expect(parseTaka('১৫০০'), 150000);
    expect(parseTaka('12,500.50'), 1250050);
    expect(parseTaka('11.28'), 1128);
    expect(parseTaka(''), isNull);
    expect(parseTaka('abc'), isNull);
  });

  test('parseTaka rejects pasted non-numbers, negatives and absurd amounts instead of crashing', () {
    for (final s in ['Infinity', 'NaN', '1e13', '-5']) {
      expect(parseTaka(s), isNull, reason: s);
    }
  });

  test('money uses South-Asian grouping and the current language digits', () {
    lang.value = 'en';
    expect(money(125000000), '৳ 12,50,000');
    lang.value = 'bn';
    expect(money(1250000), '৳ ১২,৫০০');
  });

  test('monthRange handles month ends and leap years', () {
    expect(monthRange(DateTime(2028, 2, 10)), ['2028-02-01', '2028-02-29']);
    expect(monthRange(DateTime(2026, 12, 31)), ['2026-12-01', '2026-12-31']);
  });
}
