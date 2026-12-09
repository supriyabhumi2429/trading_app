import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/stocks.dart';
import 'package:trading_app/data/feed/market_feed.dart';
import 'package:trading_app/data/feed/mock_market_feed.dart';
import 'package:trading_app/data/models/price_tick.dart';
import 'package:trading_app/data/models/quote.dart';
import 'package:trading_app/state/price_store.dart';

/// Feed whose ticks are pushed by the test.
class _ManualFeed implements MarketFeed {
  final _controller = StreamController<PriceTick>.broadcast(sync: true);
  final _rate = ValueNotifier<double>(1);

  void emit(String symbol, int ltp) => _controller
      .add(PriceTick(symbol: symbol, ltpPaise: ltp, timestamp: DateTime.now()));

  @override
  Stream<PriceTick> get ticks => _controller.stream;
  @override
  int lastPrice(String symbol) => kStocksBySymbol[symbol]!.referencePricePaise;
  @override
  int referencePrice(String symbol) =>
      kStocksBySymbol[symbol]!.referencePricePaise;
  @override
  ValueListenable<double> get ticksPerSecondPerStock => _rate;
  @override
  void setTickRate(double ticksPerSecondPerStock) =>
      _rate.value = ticksPerSecondPerStock;
  @override
  void start() {}
  @override
  void stop() {}
  @override
  void dispose() {
    _controller.close();
    _rate.dispose();
  }
}

void main() {
  group('MockMarketFeed', () {
    test('prices stay positive and on the ₹0.05 tick grid', () {
      final feed = MockMarketFeed(random: Random(42));
      for (var i = 0; i < 20000; i++) {
        final tick = feed.debugNextTick(kStocks[i % kStocks.length].symbol);
        expect(tick.ltpPaise, greaterThan(0));
        expect(tick.ltpPaise % MockMarketFeed.tickSizePaise, 0);
      }
      feed.dispose();
    });

    test('rejects non-positive tick rates', () {
      final feed = MockMarketFeed();
      expect(() => feed.setTickRate(0), throwsArgumentError);
      feed.setTickRate(5);
      expect(feed.ticksPerSecondPerStock.value, 5);
      feed.dispose();
    });
  });

  group('PriceStore', () {
    late _ManualFeed feed;
    late PriceStore store;

    setUp(() {
      feed = _ManualFeed();
      store = PriceStore(feed, coalesceToFrames: false);
    });

    tearDown(() {
      store.dispose();
      feed.dispose();
    });

    test('updates only the ticked symbol, with direction', () {
      var tcsNotifications = 0;
      var infyNotifications = 0;
      store.quote('TCS').addListener(() => tcsNotifications++);
      store.quote('INFY').addListener(() => infyNotifications++);

      final base = store.ltp('TCS');
      feed.emit('TCS', base + 500);
      expect(store.ltp('TCS'), base + 500);
      expect(store.quote('TCS').value.direction, TickDirection.up);

      feed.emit('TCS', base - 500);
      expect(store.quote('TCS').value.direction, TickDirection.down);

      expect(tcsNotifications, 2);
      expect(infyNotifications, 0);
    });

    test('an unchanged price does not notify', () {
      var notifications = 0;
      store.quote('SBIN').addListener(() => notifications++);
      feed.emit('SBIN', store.ltp('SBIN'));
      expect(notifications, 0);
    });

    test('unknown symbols are ignored', () {
      expect(() => feed.emit('NOPE', 100), returnsNormally);
    });
  });
}
