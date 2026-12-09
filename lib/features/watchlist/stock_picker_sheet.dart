import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import '../../core/stocks.dart';
import '../../data/models/quote.dart';

/// Multi-select picker over the 10 available stocks. Returns the symbols the
/// user picked (in canonical order), or an empty list if dismissed.
Future<List<String>> showStockPicker(
  BuildContext context, {
  required Set<String> alreadyAdded,
}) async {
  final picked = await showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => StockPickerSheet(alreadyAdded: alreadyAdded),
  );
  return picked ?? const [];
}

class StockPickerSheet extends StatefulWidget {
  const StockPickerSheet({super.key, required this.alreadyAdded});

  final Set<String> alreadyAdded;

  @override
  State<StockPickerSheet> createState() => _StockPickerSheetState();
}

class _StockPickerSheetState extends State<StockPickerSheet> {
  final Set<String> _picked = {};

  void _toggle(String symbol, bool selected) {
    setState(() {
      if (selected) {
        _picked.add(symbol);
      } else {
        _picked.remove(symbol);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final prices = AppScope.of(context).prices;
    final allAdded = kStocks.every((s) => widget.alreadyAdded.contains(s.symbol));
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              allAdded ? 'All stocks are already in this watchlist' : 'Add stocks',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final stock in kStocks)
                  _buildRow(stock, prices.quote(stock.symbol)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: _picked.isEmpty
                  ? null
                  : () => Navigator.of(context).pop([
                        for (final s in kStocks)
                          if (_picked.contains(s.symbol)) s.symbol,
                      ]),
              child: Text(_picked.isEmpty
                  ? 'Select stocks'
                  : 'Add ${_picked.length} '
                      '${_picked.length == 1 ? 'stock' : 'stocks'}'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(StockInfo stock, ValueListenable<Quote> quote) {
    final added = widget.alreadyAdded.contains(stock.symbol);
    return CheckboxListTile(
      dense: true,
      value: added || _picked.contains(stock.symbol),
      onChanged: added ? null : (v) => _toggle(stock.symbol, v ?? false),
      title: Text(stock.symbol,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(added ? '${stock.name} · already added' : stock.name),
      secondary: ValueListenableBuilder<Quote>(
        valueListenable: quote,
        builder: (context, q, _) =>
            Text(Money.format(q.ltp), style: AppText.numeric),
      ),
    );
  }
}
