import 'package:flutter/foundation.dart';

import '../../core/money.dart';

enum TickDirection { up, down, none }

/// The latest displayed price of one stock.
@immutable
class Quote {
  const Quote({
    required this.symbol,
    required this.ltp,
    required this.reference,
    this.direction = TickDirection.none,
  });

  final String symbol;

  /// Last traded price, in paise.
  final int ltp;

  /// Previous close, in paise.
  final int reference;

  /// Direction of the most recent move; drives the green/red flash.
  final TickDirection direction;

  int get change => ltp - reference;

  int get changeBasisPoints => Money.basisPoints(change, reference);
}
