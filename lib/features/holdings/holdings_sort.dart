import '../../data/models/holding.dart';

enum HoldingsSort {
  pnlDesc('P&L: high to low', dependsOnPrice: true),
  pnlAsc('P&L: low to high', dependsOnPrice: true),
  symbol('Symbol: A to Z', dependsOnPrice: false),
  valueDesc('Current value: high to low', dependsOnPrice: true);

  const HoldingsSort(this.label, {required this.dependsOnPrice});

  final String label;

  /// Whether the order can change when prices tick.
  final bool dependsOnPrice;

  /// Returns a new list sorted by this criterion. Ties break on symbol so the
  /// order is stable.
  List<Holding> apply(List<Holding> holdings, int Function(String) ltpOf) {
    int bySymbol(Holding a, Holding b) => a.symbol.compareTo(b.symbol);
    int pnl(Holding h) => h.pnl(ltpOf(h.symbol));
    int value(Holding h) => h.currentValue(ltpOf(h.symbol));

    final Comparator<Holding> compare = switch (this) {
      HoldingsSort.pnlDesc => (a, b) => pnl(b).compareTo(pnl(a)),
      HoldingsSort.pnlAsc => (a, b) => pnl(a).compareTo(pnl(b)),
      HoldingsSort.symbol => bySymbol,
      HoldingsSort.valueDesc => (a, b) => value(b).compareTo(value(a)),
    };
    return [...holdings]..sort((a, b) {
        final c = compare(a, b);
        return c != 0 ? c : bySymbol(a, b);
      });
  }
}
