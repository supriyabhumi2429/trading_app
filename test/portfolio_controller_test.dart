import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/config.dart';
import 'package:trading_app/data/models/trade_order.dart';
import 'package:trading_app/data/storage/local_store.dart';
import 'package:trading_app/state/portfolio_controller.dart';

void main() {
  late LocalStore store;
  late Map<String, int> prices;
  late PortfolioController portfolio;

  PortfolioController build() =>
      PortfolioController(store: store, ltpOf: (s) => prices[s]!);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await LocalStore.open();
    prices = {'TCS': 10005, 'INFY': 150000}; // ₹100.05, ₹1,500.00
    portfolio = build();
  });

  test('starts with the configured balance and nothing held', () {
    expect(portfolio.balancePaise, AppConfig.startingBalancePaise);
    expect(portfolio.holdings, isEmpty);
    expect(portfolio.orders, isEmpty);
  });

  test('buy deducts qty × LTP and creates a holding', () {
    final order =
        portfolio.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 10);
    expect(order.pricePaise, 10005);
    expect(order.valuePaise, 100050);
    expect(portfolio.balancePaise, AppConfig.startingBalancePaise - 100050);
    final h = portfolio.holdingFor('TCS')!;
    expect(h.quantity, 10);
    expect(h.investedPaise, 100050);
    expect(h.avgCostPaise, 10005);
  });

  test('second buy updates quantity and average cost', () {
    portfolio.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 10);
    prices['TCS'] = 11010;
    portfolio.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 10);
    final h = portfolio.holdingFor('TCS')!;
    expect(h.quantity, 20);
    expect(h.investedPaise, 100050 + 110100);
    expect(h.avgCostPaise, 10508); // 10507.5 rounded
  });

  test('partial sell keeps average; selling to zero removes holding', () {
    portfolio.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 10);
    prices['TCS'] = 12000;
    portfolio.placeOrder(symbol: 'TCS', side: OrderSide.sell, quantity: 4);
    expect(portfolio.heldQuantity('TCS'), 6);
    expect(portfolio.holdingFor('TCS')!.avgCostPaise, 10005);

    portfolio.placeOrder(symbol: 'TCS', side: OrderSide.sell, quantity: 6);
    expect(portfolio.holdingFor('TCS'), isNull);
    expect(
      portfolio.balancePaise,
      AppConfig.startingBalancePaise - 100050 + 10 * 12000,
    );
  });

  test('rejects buy above balance and leaves state untouched', () {
    prices['INFY'] = AppConfig.startingBalancePaise; // one share = whole wallet
    expect(
      () => portfolio.placeOrder(
          symbol: 'INFY', side: OrderSide.buy, quantity: 2),
      throwsA(isA<OrderRejected>()),
    );
    expect(portfolio.balancePaise, AppConfig.startingBalancePaise);
    expect(portfolio.orders, isEmpty);
  });

  test('rejects selling more than held', () {
    portfolio.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 2);
    expect(
      () => portfolio.placeOrder(
          symbol: 'TCS', side: OrderSide.sell, quantity: 3),
      throwsA(isA<OrderRejected>()),
    );
    expect(portfolio.heldQuantity('TCS'), 2);
  });

  test('balance, holdings and orders persist across restarts', () {
    portfolio.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 3);
    portfolio.placeOrder(symbol: 'INFY', side: OrderSide.buy, quantity: 1);

    final restored = build();
    expect(restored.balancePaise, portfolio.balancePaise);
    expect(restored.heldQuantity('TCS'), 3);
    expect(restored.heldQuantity('INFY'), 1);
    expect(restored.orders.length, 2);
    expect(restored.orders.first.symbol, 'INFY'); // newest first
  });

  test('reset restores starting state', () {
    portfolio.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 3);
    portfolio.reset();
    expect(portfolio.balancePaise, AppConfig.startingBalancePaise);
    expect(portfolio.holdings, isEmpty);
    expect(build().orders, isEmpty);
  });
}
