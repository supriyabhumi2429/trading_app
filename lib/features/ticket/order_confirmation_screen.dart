import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/tabs.dart';
import '../../app/theme.dart';
import '../../core/formatters.dart';
import '../../core/money.dart';
import '../../data/models/trade_order.dart';
import '../../widgets/key_value_row.dart';

class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({super.key, required this.order});

  final TradeOrder order;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final isBuy = order.side == OrderSide.buy;
    return Scaffold(
      appBar: AppBar(title: const Text('Order executed')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.check_circle, size: 72, color: AppColors.up),
            const SizedBox(height: 12),
            Text(
              '${isBuy ? 'Bought' : 'Sold'} ${order.quantity} ${order.symbol}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'at ${Money.format(order.pricePaise)} per share',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  children: [
                    KeyValueRow(
                      label: 'Side',
                      value: order.side.label,
                      valueColor: isBuy ? AppColors.up : AppColors.down,
                    ),
                    KeyValueRow(label: 'Quantity', value: '${order.quantity}'),
                    KeyValueRow(
                      label: 'Execution price',
                      value: Money.format(order.pricePaise),
                    ),
                    KeyValueRow(
                      label: isBuy ? 'Amount debited' : 'Amount credited',
                      value: Money.format(order.valuePaise),
                      emphasize: true,
                    ),
                    KeyValueRow(
                      label: 'Wallet balance',
                      value: Money.format(deps.portfolio.balancePaise),
                    ),
                    KeyValueRow(
                      label: 'Executed at',
                      value: formatTimestamp(order.executedAt),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {
                deps.tab.value = AppTab.holdings;
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              child: const Text('View holdings'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
