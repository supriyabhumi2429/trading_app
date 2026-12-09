import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/config.dart';
import '../../core/stocks.dart';
import '../models/price_tick.dart';
import 'market_feed.dart';

/// In-process simulated market feed.
///
/// * **Pricing:** each tick moves one stock by a small Gaussian shock with a
///   gentle pull back towards its previous close, so prices wander
///   realistically but never drift off forever. Prices are snapped to the
///   NSE tick size of ₹0.05 and kept in integer paise.
/// * **Rate:** a fixed 20 ms scheduler works out how many ticks are "owed"
///   since the last run (`elapsed × rate × stocks`) and emits exactly that
///   many, on randomly chosen stocks. Throughput therefore matches the
///   configured rate regardless of timer jitter, and the rate can change at
///   runtime without restarting anything.
class MockMarketFeed implements MarketFeed {
  MockMarketFeed({
    double ticksPerSecondPerStock = AppConfig.defaultTicksPerSecondPerStock,
    List<StockInfo> stocks = kStocks,
    math.Random? random,
  })  : _stocks = stocks,
        _random = random ?? math.Random(),
        _rate = ValueNotifier(ticksPerSecondPerStock) {
    for (final stock in stocks) {
      _prices[stock.symbol] = stock.referencePricePaise;
      _reference[stock.symbol] = stock.referencePricePaise;
    }
  }

  static const Duration _schedulerPeriod = Duration(milliseconds: 20);

  /// Standard deviation of a single tick, as a fraction of price.
  static const double _volatilityPerTick = 0.0006;

  /// Fraction of the gap to the previous close closed on each tick.
  static const double _meanReversion = 0.002;

  static const int tickSizePaise = 5;

  final List<StockInfo> _stocks;
  final math.Random _random;
  final ValueNotifier<double> _rate;
  final Map<String, int> _prices = {};
  final Map<String, int> _reference = {};
  final StreamController<PriceTick> _controller =
      StreamController<PriceTick>.broadcast();
  final Stopwatch _clock = Stopwatch();

  Timer? _timer;
  Duration _lastElapsed = Duration.zero;
  double _owedTicks = 0;

  @override
  Stream<PriceTick> get ticks => _controller.stream;

  @override
  ValueListenable<double> get ticksPerSecondPerStock => _rate;

  @override
  int lastPrice(String symbol) =>
      _prices[symbol] ?? (throw ArgumentError.value(symbol, 'symbol'));

  @override
  int referencePrice(String symbol) =>
      _reference[symbol] ?? (throw ArgumentError.value(symbol, 'symbol'));

  @override
  void setTickRate(double ticksPerSecondPerStock) {
    if (ticksPerSecondPerStock.isNaN || ticksPerSecondPerStock <= 0) {
      throw ArgumentError.value(
          ticksPerSecondPerStock, 'ticksPerSecondPerStock', 'must be > 0');
    }
    _rate.value = ticksPerSecondPerStock;
  }

  @override
  void start() {
    if (_timer != null) return;
    _clock
      ..reset()
      ..start();
    _lastElapsed = Duration.zero;
    _owedTicks = 0;
    _timer = Timer.periodic(_schedulerPeriod, (_) => _pump());
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;
    _clock.stop();
  }

  @override
  void dispose() {
    stop();
    _controller.close();
    _rate.dispose();
  }

  void _pump() {
    final now = _clock.elapsed;
    final seconds = (now - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = now;

    final perSecond = _rate.value * _stocks.length;
    // Cap catch-up at one second's worth so a pause (debugger, sleeping
    // laptop) doesn't release a huge burst.
    _owedTicks = math.min(_owedTicks + seconds * perSecond, perSecond);

    final timestamp = DateTime.now();
    while (_owedTicks >= 1) {
      _owedTicks -= 1;
      final stock = _stocks[_random.nextInt(_stocks.length)];
      _controller.add(_nextTick(stock, timestamp));
    }
  }

  /// Advances [symbol] by one tick without emitting it. For tests.
  @visibleForTesting
  PriceTick debugNextTick(String symbol) =>
      _nextTick(_stocks.firstWhere((s) => s.symbol == symbol), DateTime.now());

  PriceTick _nextTick(StockInfo stock, DateTime timestamp) {
    final current = _prices[stock.symbol]!;
    final shock = _gaussian() * _volatilityPerTick * current;
    final pull = (stock.referencePricePaise - current) * _meanReversion;
    var next = ((current + shock + pull) / tickSizePaise).round() * tickSizePaise;
    if (next < tickSizePaise) next = tickSizePaise;
    _prices[stock.symbol] = next;
    return PriceTick(symbol: stock.symbol, ltpPaise: next, timestamp: timestamp);
  }

  /// Standard normal sample (Box–Muller).
  double _gaussian() {
    var u = 0.0;
    while (u == 0) {
      u = _random.nextDouble();
    }
    final v = _random.nextDouble();
    return math.sqrt(-2 * math.log(u)) * math.cos(2 * math.pi * v);
  }
}
