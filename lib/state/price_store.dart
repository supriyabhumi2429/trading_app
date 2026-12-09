import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../core/stocks.dart';
import '../data/feed/market_feed.dart';
import '../data/models/price_tick.dart';
import '../data/models/quote.dart';

/// The single source of truth for prices in the UI.
///
/// * One [ValueNotifier] per symbol. A widget listens only to the symbols it
///   shows, so a tick for INFY rebuilds only INFY cells, never whole lists.
/// * Ticks arriving between two frames are coalesced: the store keeps only
///   the latest price per symbol and publishes once per frame. At 200+
///   ticks/sec the UI still does at most one update per symbol per frame,
///   which keeps it smooth under load.
/// * The store lives for the whole app, independent of any screen, so prices
///   are always current when the user navigates back.
class PriceStore {
  PriceStore(this._feed, {this.coalesceToFrames = true}) {
    for (final stock in kStocks) {
      _quotes[stock.symbol] = ValueNotifier(Quote(
        symbol: stock.symbol,
        ltp: _feed.lastPrice(stock.symbol),
        reference: _feed.referencePrice(stock.symbol),
      ));
    }
    _subscription = _feed.ticks.listen(_onTick);
    _throughputTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _ticksPerSecond.value = _tickCount;
      _tickCount = 0;
    });
  }

  final MarketFeed _feed;

  /// When false, ticks are applied immediately. Used by unit tests that run
  /// without a frame scheduler.
  final bool coalesceToFrames;

  final Map<String, ValueNotifier<Quote>> _quotes = {};
  final Map<String, int> _pending = {};
  final ValueNotifier<int> _ticksPerSecond = ValueNotifier(0);
  late final StreamSubscription<PriceTick> _subscription;
  late final Timer _throughputTimer;
  int _tickCount = 0;
  bool _flushScheduled = false;
  bool _disposed = false;

  ValueListenable<Quote> quote(String symbol) =>
      _quotes[symbol] ?? (throw ArgumentError.value(symbol, 'symbol'));

  /// The LTP currently displayed for [symbol].
  int ltp(String symbol) => quote(symbol).value.ltp;

  /// Notifies when any of [symbols] changes price.
  Listenable quotes(Iterable<String> symbols) =>
      Listenable.merge([for (final s in symbols) quote(s)]);

  /// Raw ticks received in the last second (for the debug throughput chip).
  ValueListenable<int> get ticksPerSecond => _ticksPerSecond;

  MarketFeed get feed => _feed;

  void _onTick(PriceTick tick) {
    if (_disposed || !_quotes.containsKey(tick.symbol)) return;
    _tickCount++;
    _pending[tick.symbol] = tick.ltpPaise;
    if (!coalesceToFrames) {
      _flush();
      return;
    }
    if (_flushScheduled) return;
    _flushScheduled = true;
    SchedulerBinding.instance.scheduleFrameCallback((_) => _flush());
  }

  void _flush() {
    _flushScheduled = false;
    if (_disposed) return;
    for (final entry in _pending.entries) {
      final notifier = _quotes[entry.key]!;
      final current = notifier.value;
      if (current.ltp == entry.value) continue; // nothing visible changed
      notifier.value = Quote(
        symbol: current.symbol,
        ltp: entry.value,
        reference: current.reference,
        direction:
            entry.value > current.ltp ? TickDirection.up : TickDirection.down,
      );
    }
    _pending.clear();
  }

  void dispose() {
    _disposed = true;
    _subscription.cancel();
    _throughputTimer.cancel();
    for (final notifier in _quotes.values) {
      notifier.dispose();
    }
    _ticksPerSecond.dispose();
  }
}
