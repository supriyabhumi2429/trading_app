import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/config.dart';
import '../core/stocks.dart';
import '../data/models/holding.dart';
import '../data/models/trade_order.dart';
import '../data/storage/local_store.dart';
import 'order_validator.dart';

class OrderRejected implements Exception {
  const OrderRejected(this.message);
  final String message;

  @override
  String toString() => 'OrderRejected: $message';
}

/// Wallet balance, holdings and order history. Persisted on every change.
class PortfolioController extends ChangeNotifier {
  PortfolioController({
    required LocalStore store,
    required int Function(String symbol) ltpOf,
    DateTime Function()? clock,
  })  : _store = store,
        _ltpOf = ltpOf,
        _clock = clock ?? DateTime.now {
    _load();
  }

  static const storageKey = 'portfolio.v1';

  final LocalStore _store;
  final int Function(String symbol) _ltpOf;
  final DateTime Function() _clock;

  int _balance = AppConfig.startingBalancePaise;
  final Map<String, Holding> _holdings = {};
  final List<TradeOrder> _orders = []; // newest first
  int _orderSeq = 0;

  int get balancePaise => _balance;

  List<Holding> get holdings => List.unmodifiable(_holdings.values);

  List<TradeOrder> get orders => List.unmodifiable(_orders);

  Holding? holdingFor(String symbol) => _holdings[symbol];

  int heldQuantity(String symbol) => _holdings[symbol]?.quantity ?? 0;

  /// Executes a market order at the LTP displayed **right now**.
  ///
  /// Validation runs again here, against that exact price, so a price move
  /// between typing and tapping can never overdraw the wallet.
  /// Throws [OrderRejected] if the order is not allowed.
  TradeOrder placeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) {
    if (!isKnownSymbol(symbol)) throw OrderRejected('Unknown symbol $symbol');
    final price = _ltpOf(symbol);
    final error = OrderValidator.validate(
      side: side,
      quantity: quantity,
      pricePaise: price,
      balancePaise: _balance,
      heldQuantity: heldQuantity(symbol),
    );
    if (error != null) throw OrderRejected(error);

    final value = quantity * price;
    final existing = _holdings[symbol];
    switch (side) {
      case OrderSide.buy:
        _balance -= value;
        _holdings[symbol] = Holding(
          symbol: symbol,
          quantity: (existing?.quantity ?? 0) + quantity,
          investedPaise: (existing?.investedPaise ?? 0) + value,
        );
      case OrderSide.sell:
        final holding = existing!;
        final remaining = holding.quantity - quantity;
        _balance += value;
        if (remaining == 0) {
          _holdings.remove(symbol);
        } else {
          // Average-cost method: selling keeps the average unchanged, so the
          // invested amount shrinks proportionally (rounded to the paisa).
          _holdings[symbol] = Holding(
            symbol: symbol,
            quantity: remaining,
            investedPaise:
                (holding.investedPaise * remaining + holding.quantity ~/ 2) ~/
                    holding.quantity,
          );
        }
    }

    final executedAt = _clock();
    final order = TradeOrder(
      id: 'ord-${executedAt.microsecondsSinceEpoch}-${_orderSeq++}',
      symbol: symbol,
      side: side,
      quantity: quantity,
      pricePaise: price,
      executedAt: executedAt,
    );
    _orders.insert(0, order);
    if (_orders.length > AppConfig.maxStoredOrders) _orders.removeLast();
    _commit();
    return order;
  }

  /// Clears holdings and history and restores the starting balance.
  void reset() {
    _balance = AppConfig.startingBalancePaise;
    _holdings.clear();
    _orders.clear();
    _commit();
  }

  void _commit() {
    notifyListeners();
    unawaited(_store.writeJson(storageKey, {
      'balancePaise': _balance,
      'holdings': [for (final h in _holdings.values) h.toJson()],
      'orders': [for (final o in _orders) o.toJson()],
    }));
  }

  void _load() {
    final json = _store.readJson(storageKey);
    if (json == null) return;
    final balance = json['balancePaise'];
    if (balance is int && balance >= 0) _balance = balance;
    final holdings = json['holdings'];
    if (holdings is List) {
      for (final item in holdings) {
        final holding = Holding.tryFromJson(item);
        if (holding != null) _holdings[holding.symbol] = holding;
      }
    }
    final orders = json['orders'];
    if (orders is List) {
      for (final item in orders) {
        final order = TradeOrder.tryFromJson(item);
        if (order != null) _orders.add(order);
      }
    }
  }
}
