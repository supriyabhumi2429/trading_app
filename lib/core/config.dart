/// App-wide tunables in one place.
abstract final class AppConfig {
  /// Default mock-feed rate, in ticks per second **per stock**.
  static const double defaultTicksPerSecondPerStock = 2;

  /// Rates offered by the debug tick-rate sheet. 5+ is the stress level
  /// (5 ticks/sec × 10 stocks = 50 ticks/sec overall).
  static const List<double> tickRateOptions = [0.5, 1, 2, 5, 10, 20];

  /// Starting wallet balance: ₹10,00,000, stored in paise.
  static const int startingBalancePaise = 100000000;

  /// Upper bound for a single order, guards against absurd input.
  static const int maxOrderQuantity = 100000;

  /// Order history kept in storage (newest first).
  static const int maxStoredOrders = 500;

  static const int maxWatchlistNameLength = 30;

  /// How long a price cell flashes green/red after an update.
  static const Duration flashDuration = Duration(milliseconds: 450);
}
