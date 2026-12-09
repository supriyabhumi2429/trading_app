import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/data/models/trade_order.dart';
import 'package:trading_app/state/order_validator.dart';

void main() {
  group('parseQuantity', () {
    test('accepts positive whole numbers', () {
      expect(OrderValidator.parseQuantity('10').quantity, 10);
      expect(OrderValidator.parseQuantity(' 7 ').quantity, 7);
    });

    test('rejects empty, fractional, negative, zero and junk input', () {
      for (final input in ['', '   ', '1.5', '0.5', '2,5', '-3', '0', 'abc', '1e3']) {
        final result = OrderValidator.parseQuantity(input);
        expect(result.quantity, isNull, reason: 'input "$input"');
        expect(result.error, isNotNull, reason: 'input "$input"');
      }
    });

    test('gives specific messages', () {
      expect(OrderValidator.parseQuantity('1.5').error, contains('whole number'));
      expect(OrderValidator.parseQuantity('-3').error, contains('greater than zero'));
      expect(OrderValidator.parseQuantity('0').error, contains('greater than zero'));
    });
  });

  group('validate', () {
    test('buy within balance passes', () {
      expect(
        OrderValidator.validate(
          side: OrderSide.buy,
          quantity: 10,
          pricePaise: 10000,
          balancePaise: 100000,
          heldQuantity: 0,
        ),
        isNull,
      );
    });

    test('buy above balance is blocked', () {
      expect(
        OrderValidator.validate(
          side: OrderSide.buy,
          quantity: 11,
          pricePaise: 10000,
          balancePaise: 100000,
          heldQuantity: 0,
        ),
        contains('Insufficient balance'),
      );
    });

    test('sell more than held is blocked', () {
      expect(
        OrderValidator.validate(
          side: OrderSide.sell,
          quantity: 6,
          pricePaise: 10000,
          balancePaise: 0,
          heldQuantity: 5,
        ),
        contains('at most 5'),
      );
      expect(
        OrderValidator.validate(
          side: OrderSide.sell,
          quantity: 1,
          pricePaise: 10000,
          balancePaise: 0,
          heldQuantity: 0,
        ),
        isNotNull,
      );
    });
  });
}
