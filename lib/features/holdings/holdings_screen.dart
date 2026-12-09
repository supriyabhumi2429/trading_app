import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/tabs.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import '../../data/models/holding.dart';
import '../../data/models/trade_order.dart';
import '../../state/price_store.dart';
import '../../widgets/empty_state.dart';
import '../ticket/order_ticket_screen.dart';
import 'holding_row.dart';
import 'holdings_sort.dart';

/// Portfolio with live P&L.
///
/// * The screen rebuilds only when holdings change (orders), not on ticks.
/// * [_HoldingsSummary] and each [HoldingRow] listen to prices themselves.
/// * [_SortedHoldingsList] re-sorts on ticks but calls setState only when
///   the order actually changes (e.g. a row crosses from loss to gain).
class HoldingsScreen extends StatefulWidget {
  const HoldingsScreen({super.key});

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  HoldingsSort _sort = HoldingsSort.pnlDesc;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Holdings'),
        actions: [
          PopupMenuButton<HoldingsSort>(
            tooltip: 'Sort',
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (s) => setState(() => _sort = s),
            itemBuilder: (_) => [
              for (final s in HoldingsSort.values)
                PopupMenuItem(value: s, child: Text(s.label)),
            ],
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: deps.portfolio,
        builder: (context, _) {
          final holdings = deps.portfolio.holdings;
          if (holdings.isEmpty) {
            return EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No holdings yet',
              message: 'Buy a stock from your watchlist or the Markets tab '
                  'and it will show up here with live P&L.',
              action: FilledButton(
                onPressed: () => deps.tab.value = AppTab.markets,
                child: const Text('Browse markets'),
              ),
            );
          }
          return Column(
            children: [
              _HoldingsSummary(holdings: holdings, prices: deps.prices),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                child: Row(
                  children: [
                    Text(
                      '${holdings.length} '
                      '${holdings.length == 1 ? 'holding' : 'holdings'}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const Spacer(),
                    Text(
                      'Sorted by ${_sort.label}',
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _SortedHoldingsList(
                  holdings: holdings,
                  sort: _sort,
                  prices: deps.prices,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HoldingsSummary extends StatelessWidget {
  const _HoldingsSummary({required this.holdings, required this.prices});

  final List<Holding> holdings;
  final PriceStore prices;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: prices.quotes(holdings.map((h) => h.symbol)),
      builder: (context, _) {
        // Same integer formulas as each row, so the summary always equals
        // the sum of the rows exactly.
        var invested = 0;
        var current = 0;
        for (final h in holdings) {
          invested += h.investedPaise;
          current += h.currentValue(prices.ltp(h.symbol));
        }
        final pnl = current - invested;
        final pnlColor = AppColors.forSign(pnl);
        return Card(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Current value',
                    style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 2),
                Text(
                  Money.format(current),
                  style: AppText.numeric
                      .copyWith(fontSize: 26, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryFigure(
                        label: 'Invested',
                        value: Money.format(invested),
                      ),
                    ),
                    Expanded(
                      child: _SummaryFigure(
                        label: 'Total P&L',
                        value: Money.signed(pnl, withSymbol: true),
                        color: pnlColor,
                        alignEnd: true,
                      ),
                    ),
                    Expanded(
                      child: _SummaryFigure(
                        label: 'P&L %',
                        value: Money.percent(Money.basisPoints(pnl, invested)),
                        color: pnlColor,
                        alignEnd: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SummaryFigure extends StatelessWidget {
  const _SummaryFigure({
    required this.label,
    required this.value,
    this.color,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color? color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: AppText.numeric
                .copyWith(fontWeight: FontWeight.w600, color: color),
          ),
        ),
      ],
    );
  }
}

class _SortedHoldingsList extends StatefulWidget {
  const _SortedHoldingsList({
    required this.holdings,
    required this.sort,
    required this.prices,
  });

  final List<Holding> holdings;
  final HoldingsSort sort;
  final PriceStore prices;

  @override
  State<_SortedHoldingsList> createState() => _SortedHoldingsListState();
}

class _SortedHoldingsListState extends State<_SortedHoldingsList> {
  late List<Holding> _ordered;
  Listenable? _subscription;

  @override
  void initState() {
    super.initState();
    _resubscribe();
    _ordered = _computeOrder();
  }

  @override
  void didUpdateWidget(_SortedHoldingsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.holdings, widget.holdings) ||
        oldWidget.sort != widget.sort) {
      _resubscribe();
      _ordered = _computeOrder();
    }
  }

  @override
  void dispose() {
    _subscription?.removeListener(_onPrices);
    super.dispose();
  }

  void _resubscribe() {
    _subscription?.removeListener(_onPrices);
    _subscription = widget.sort.dependsOnPrice
        ? (widget.prices.quotes(widget.holdings.map((h) => h.symbol))
          ..addListener(_onPrices))
        : null;
  }

  List<Holding> _computeOrder() =>
      widget.sort.apply(widget.holdings, widget.prices.ltp);

  void _onPrices() {
    final next = _computeOrder();
    if (!listEquals(
      next.map((h) => h.symbol).toList(),
      _ordered.map((h) => h.symbol).toList(),
    )) {
      setState(() => _ordered = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      itemExtent: HoldingRow.height,
      children: [
        for (final holding in _ordered)
          HoldingRow(
            key: ValueKey(holding.symbol),
            holding: holding,
            onTap: () => OrderTicketScreen.open(
              context,
              holding.symbol,
              side: OrderSide.sell,
            ),
          ),
      ],
    );
  }
}
