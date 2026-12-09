import '../core/config.dart';
import '../core/money.dart';
import '../data/models/trade_order.dart';

/// Result of parsing the quantity text field.
class QuantityInput {
  const QuantityInput.valid(int this.quantity) : error = null;
  const QuantityInput.invalid(String this.error) : quantity = null;

  final int? quantity;
  final String? error;
}

/// Pure order-validation rules, shared by the ticket UI (inline errors) and
/// the portfolio (final check at submission).
abstract final class OrderValidator {
  static final RegExp _integer = RegExp(r'^[+-]?\d+$');
  static final RegExp _decimal = RegExp(r'^[+-]?\d*[.,]\d*$');

  static QuantityInput parseQuantity(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return const QuantityInput.invalid('Enter a quantity');
    if (_decimal.hasMatch(text)) {
      return const QuantityInput.invalid(
          'Quantity must be a whole number (no fractions)');
    }
    if (!_integer.hasMatch(text)) {
      return const QuantityInput.invalid('Enter a valid whole number');
    }
    final value = int.tryParse(text);
    if (value == null) {
      return const QuantityInput.invalid('Quantity is too large');
    }
    if (value <= 0) {
      return const QuantityInput.invalid('Quantity must be greater than zero');
    }
    return QuantityInput.valid(value);
  }

  /// Returns an error message, or null if the order may be placed.
  static String? validate({
    required OrderSide side,
    required int quantity,
    required int pricePaise,
    required int balancePaise,
    required int heldQuantity,
  }) {
    if (quantity <= 0) return 'Quantity must be greater than zero';
    if (quantity > AppConfig.maxOrderQuantity) {
      return 'Maximum quantity per order is ${AppConfig.maxOrderQuantity}';
    }
    if (pricePaise <= 0) return 'Price unavailable, try again';
    switch (side) {
      case OrderSide.buy:
        final value = quantity * pricePaise;
        if (value > balancePaise) {
          return 'Insufficient balance: order value ${Money.format(value)} '
              'exceeds available ${Money.format(balancePaise)}';
        }
      case OrderSide.sell:
        if (heldQuantity == 0) return "You don't hold this stock";
        if (quantity > heldQuantity) {
          return 'You can sell at most $heldQuantity (quantity held)';
        }
    }
    return null;
  }
}
