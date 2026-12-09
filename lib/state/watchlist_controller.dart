import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../core/config.dart';
import '../core/stocks.dart';
import '../data/models/watchlist.dart';
import '../data/storage/local_store.dart';

/// Owns all watchlists and persists every change immediately.
class WatchlistController extends ChangeNotifier {
  WatchlistController(this._store) {
    _load();
  }

  static const storageKey = 'watchlists.v1';
  static const defaultSymbols = ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK'];

  final LocalStore _store;
  final List<Watchlist> _lists = [];
  String? _selectedId;
  int _idSeq = 0;

  List<Watchlist> get watchlists => List.unmodifiable(_lists);

  /// The watchlist shown on screen; null only when there are none.
  Watchlist? get selected {
    for (final w in _lists) {
      if (w.id == _selectedId) return w;
    }
    return _lists.isEmpty ? null : _lists.first;
  }

  Watchlist? byId(String id) {
    final i = _indexOf(id);
    return i < 0 ? null : _lists[i];
  }

  /// Returns an error message, or null if [raw] is an acceptable name.
  String? validateName(String raw, {String? excludingId}) {
    final name = raw.trim();
    if (name.isEmpty) return 'Name cannot be empty';
    if (name.length > AppConfig.maxWatchlistNameLength) {
      return 'Name must be at most ${AppConfig.maxWatchlistNameLength} characters';
    }
    final lower = name.toLowerCase();
    final taken = _lists
        .any((w) => w.id != excludingId && w.name.toLowerCase() == lower);
    if (taken) return 'A watchlist named "$name" already exists';
    return null;
  }

  Watchlist create(String rawName) {
    final error = validateName(rawName);
    if (error != null) throw ArgumentError(error);
    final watchlist =
        Watchlist(id: _newId(), name: rawName.trim(), symbols: const []);
    _lists.add(watchlist);
    _selectedId = watchlist.id;
    _commit();
    return watchlist;
  }

  void rename(String id, String rawName) {
    final error = validateName(rawName, excludingId: id);
    if (error != null) throw ArgumentError(error);
    _update(id, (w) => w.copyWith(name: rawName.trim()));
  }

  void delete(String id) {
    final index = _indexOf(id);
    if (index < 0) return;
    _lists.removeAt(index);
    if (selected == null || _selectedId == id) {
      _selectedId = _lists.isEmpty
          ? null
          : _lists[math.min(index, _lists.length - 1)].id;
    }
    _commit();
  }

  void select(String id) {
    if (_indexOf(id) < 0 || _selectedId == id) return;
    _selectedId = id;
    _commit();
  }

  /// Appends [symbols], skipping unknown symbols and ones already present.
  void addSymbols(String id, Iterable<String> symbols) => _update(id, (w) {
        final next = [...w.symbols];
        for (final s in symbols) {
          if (isKnownSymbol(s) && !next.contains(s)) next.add(s);
        }
        return next.length == w.symbols.length ? w : w.copyWith(symbols: next);
      });

  /// Re-inserts a symbol at [index] (used by "Undo" after a removal).
  void insertSymbol(String id, String symbol, int index) => _update(id, (w) {
        if (!isKnownSymbol(symbol) || w.symbols.contains(symbol)) return w;
        final next = [...w.symbols];
        next.insert(index.clamp(0, next.length), symbol);
        return w.copyWith(symbols: next);
      });

  void removeSymbol(String id, String symbol) => _update(id, (w) {
        if (!w.symbols.contains(symbol)) return w;
        return w.copyWith(symbols: [...w.symbols]..remove(symbol));
      });

  /// Moves the symbol at [from] so that it ends up at index [to].
  void moveSymbol(String id, int from, int to) => _update(id, (w) {
        final length = w.symbols.length;
        if (from == to || from < 0 || to < 0 || from >= length || to >= length) {
          return w;
        }
        final next = [...w.symbols];
        next.insert(to, next.removeAt(from));
        return w.copyWith(symbols: next);
      });

  int _indexOf(String id) => _lists.indexWhere((w) => w.id == id);

  void _update(String id, Watchlist Function(Watchlist) change) {
    final index = _indexOf(id);
    if (index < 0) return;
    final next = change(_lists[index]);
    if (identical(next, _lists[index])) return;
    _lists[index] = next;
    _commit();
  }

  void _commit() {
    notifyListeners();
    unawaited(_store.writeJson(storageKey, {
      'selectedId': _selectedId,
      'lists': [for (final w in _lists) w.toJson()],
    }));
  }

  String _newId() => 'wl-${DateTime.now().microsecondsSinceEpoch}-${_idSeq++}';

  void _load() {
    final json = _store.readJson(storageKey);
    if (json == null) {
      // First launch: seed one watchlist so the screen isn't blank.
      final starter = Watchlist(
          id: _newId(), name: 'My Watchlist', symbols: defaultSymbols);
      _lists.add(starter);
      _selectedId = starter.id;
      return;
    }
    final rawLists = json['lists'];
    if (rawLists is List) {
      final seenIds = <String>{};
      for (final item in rawLists) {
        final watchlist = Watchlist.tryFromJson(item);
        if (watchlist != null && seenIds.add(watchlist.id)) {
          _lists.add(watchlist);
        }
      }
    }
    final selectedId = json['selectedId'];
    _selectedId = selectedId is String ? selectedId : null;
  }
}
