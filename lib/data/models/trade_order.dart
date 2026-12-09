import 'package:flutter/foundation.dart';

import '../../core/stocks.dart';

enum OrderSide {
  buy('BUY'),
  sell('SELL');

  const OrderSide(this.label);
  final String label;
}

/// An executed (simulated) market order.
@immutable
class TradeOrder {
  const TradeOrder({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.pricePaise,
    required this.executedAt,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  /// The LTP at the moment of submission.
  final int pricePaise;
  final DateTime executedAt;

  int get valuePaise => quantity * pricePaise;

  Map<String, Object?> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity,
        'pricePaise': pricePaise,
        'executedAt': executedAt.toIso8601String(),
      };

  static TradeOrder? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final symbol = json['symbol'];
    final side = OrderSide.values.asNameMap()[json['side']];
    final quantity = json['quantity'];
    final price = json['pricePaise'];
    final rawTime = json['executedAt'];
    final executedAt = rawTime is String ? DateTime.tryParse(rawTime) : null;
    if (id is! String ||
        symbol is! String ||
        !isKnownSymbol(symbol) ||
        side == null ||
        quantity is! int ||
        price is! int ||
        executedAt == null) {
      return null;
    }
    return TradeOrder(
      id: id,
      symbol: symbol,
      side: side,
      quantity: quantity,
      pricePaise: price,
      executedAt: executedAt,
    );
  }
}
