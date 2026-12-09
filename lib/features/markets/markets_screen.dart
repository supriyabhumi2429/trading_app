import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/stocks.dart';
import '../../widgets/quote_row.dart';
import '../ticket/order_ticket_screen.dart';
import 'tick_rate_sheet.dart';

/// Live market overview for all 10 stocks.
///
/// The list itself never rebuilds on ticks; each [QuoteRow] listens to its
/// own symbol only.
class MarketsScreen extends StatelessWidget {
  const MarketsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prices = AppScope.of(context).prices;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Markets'),
        actions: [
          ValueListenableBuilder<int>(
            valueListenable: prices.ticksPerSecond,
            builder: (context, tps, _) => Center(
              child: Text(
                '$tps ticks/s',
                style: AppText.numeric
                    .copyWith(fontSize: 12, color: AppColors.muted),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Feed tick rate',
            icon: const Icon(Icons.speed),
            onPressed: () => showTickRateSheet(context),
          ),
        ],
      ),
      body: Column(
        children: [
          const _ColumnHeader(),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemExtent: QuoteRow.height,
              itemCount: kStocks.length,
              itemBuilder: (context, index) {
                final symbol = kStocks[index].symbol;
                return QuoteRow(
                  key: ValueKey(symbol),
                  symbol: symbol,
                  onTap: () => OrderTicketScreen.open(context, symbol),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ColumnHeader extends StatelessWidget {
  const _ColumnHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 12, color: AppColors.muted);
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Expanded(child: Text('SYMBOL', style: style)),
          Text('LTP · CHANGE (%)', style: style),
        ],
      ),
    );
  }
}
