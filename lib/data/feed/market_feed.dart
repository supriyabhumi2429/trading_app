import 'package:flutter/foundation.dart';

import '../models/price_tick.dart';

/// A source of live prices. The app talks only to this interface, so the mock
/// could be swapped for a real WebSocket feed without touching the UI.
abstract interface class MarketFeed {
  /// Broadcast stream of raw ticks for all symbols.
  Stream<PriceTick> get ticks;

  /// Most recent price emitted for [symbol] (or its starting price).
  int lastPrice(String symbol);

  /// Previous close for [symbol]; the baseline for change / change %.
  int referencePrice(String symbol);

  /// Current configured rate, in ticks per second per stock.
  ValueListenable<double> get ticksPerSecondPerStock;

  void setTickRate(double ticksPerSecondPerStock);

  void start();

  void stop();

  void dispose();
}
