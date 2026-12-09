import 'package:flutter/foundation.dart';

/// A single raw price update emitted by a market feed.
@immutable
class PriceTick {
  const PriceTick({
    required this.symbol,
    required this.ltpPaise,
    required this.timestamp,
  });

  final String symbol;
  final int ltpPaise;
  final DateTime timestamp;
}
