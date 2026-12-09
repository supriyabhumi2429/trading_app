import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money.dart';

void main() {
  group('Money.format', () {
    test('formats paise with Indian grouping', () {
      expect(Money.format(0), '₹0.00');
      expect(Money.format(5), '₹0.05');
      expect(Money.format(99999), '₹999.99');
      expect(Money.format(100000), '₹1,000.00');
      expect(Money.format(12345678), '₹1,23,456.78');
      expect(Money.format(100000000), '₹10,00,000.00');
    });

    test('handles negatives and symbol toggle', () {
      expect(Money.format(-150), '-₹1.50');
      expect(Money.format(-150, withSymbol: false), '-1.50');
    });

    test('signed adds + only for positive values', () {
      expect(Money.signed(250), '+2.50');
      expect(Money.signed(-250), '-2.50');
      expect(Money.signed(0), '0.00');
    });
  });

  group('percent', () {
    test('basis points round correctly', () {
      expect(Money.basisPoints(1, 3), 3333);
      expect(Money.basisPoints(-1, 3), -3333);
      expect(Money.basisPoints(5, 0), 0);
    });

    test('formats basis points', () {
      expect(Money.percent(1234), '+12.34%');
      expect(Money.percent(-5), '-0.05%');
      expect(Money.percent(0), '0.00%');
    });
  });

  test('integer paise sums never drift', () {
    // 0.1 + 0.2 != 0.3 in doubles; in paise it is exact.
    expect(Money.format(10 + 20), '₹0.30');
    var total = 0;
    for (var i = 0; i < 1000; i++) {
      total += 10; // ₹0.10
    }
    expect(Money.format(total), '₹100.00');
  });
}
