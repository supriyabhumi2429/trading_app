import 'package:flutter/foundation.dart';

import '../../core/stocks.dart';

@immutable
class Watchlist {
  Watchlist({
    required this.id,
    required this.name,
    required List<String> symbols,
  }) : symbols = List.unmodifiable(symbols);

  final String id;
  final String name;

  /// Symbols in display order. Unique, all from [kStocks].
  final List<String> symbols;

  Watchlist copyWith({String? name, List<String>? symbols}) => Watchlist(
        id: id,
        name: name ?? this.name,
        symbols: symbols ?? this.symbols,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'symbols': symbols,
      };

  /// Parses stored JSON, dropping unknown or duplicate symbols.
  /// Returns null if the entry is malformed.
  static Watchlist? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    final symbols = json['symbols'];
    if (id is! String || name is! String || symbols is! List) return null;
    final seen = <String>{};
    return Watchlist(
      id: id,
      name: name,
      symbols: [
        for (final s in symbols)
          if (s is String && isKnownSymbol(s) && seen.add(s)) s,
      ],
    );
  }
}
