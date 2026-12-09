import 'package:flutter/foundation.dart';

import '../../core/money.dart';
import '../../core/stocks.dart';

/// A position in one stock.
///
/// Stores the total amount invested rather than the average cost, so all
/// arithmetic stays in exact integer paise. The average is derived only for
/// display.
@immutable
class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.investedPaise,
  });

  final String symbol;
  final int quantity;
  final int investedPaise;

  /// Average cost per share, rounded to the nearest paisa for display.
  int get avgCostPaise => quantity == 0 ? 0 : (investedPaise / quantity).round();

  int currentValue(int ltpPaise) => quantity * ltpPaise;

  int pnl(int ltpPaise) => currentValue(ltpPaise) - investedPaise;

  int pnlBasisPoints(int ltpPaise) =>
      Money.basisPoints(pnl(ltpPaise), investedPaise);

  Map<String, Object?> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'investedPaise': investedPaise,
      };

  static Holding? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final symbol = json['symbol'];
    final quantity = json['quantity'];
    final invested = json['investedPaise'];
    if (symbol is! String || !isKnownSymbol(symbol)) return null;
    if (quantity is! int || quantity <= 0) return null;
    if (invested is! int || invested < 0) return null;
    return Holding(symbol: symbol, quantity: quantity, investedPaise: invested);
  }
}
