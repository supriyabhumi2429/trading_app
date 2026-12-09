import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/config.dart';
import '../../core/formatters.dart';
import '../../core/money.dart';
import '../../data/models/trade_order.dart';
import '../../state/portfolio_controller.dart';
import '../../widgets/empty_state.dart';

/// Wallet balance and persisted order history (newest first).
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  Future<void> _confirmReset(
      BuildContext context, PortfolioController portfolio) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset account?'),
        content: Text(
          'Clears all holdings and order history and restores the wallet to '
          '${Money.format(AppConfig.startingBalancePaise)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.down),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) portfolio.reset();
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolio;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Account actions',
            onSelected: (_) => _confirmReset(context, portfolio),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'reset', child: Text('Reset account')),
            ],
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: portfolio,
        builder: (context, _) {
          final orders = portfolio.orders;
          return Column(
            children: [
              Card(
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.account_balance_wallet_outlined),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text('Wallet balance',
                            style: TextStyle(color: AppColors.muted)),
                      ),
                      Text(
                        Money.format(portfolio.balancePaise),
                        style: AppText.numeric.copyWith(
                            fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: orders.isEmpty
                    ? const EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'No orders yet',
                        message: 'Orders you place will be listed here.',
                      )
                    : ListView.separated(
                        itemCount: orders.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) =>
                            _OrderTile(order: orders[index]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final TradeOrder order;

  @override
  Widget build(BuildContext context) {
    final color = order.side == OrderSide.buy ? AppColors.up : AppColors.down;
    return ListTile(
      dense: true,
      leading: Container(
        width: 48,
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(4),
        ),
        alignment: Alignment.center,
        child: Text(
          order.side.label,
          style: TextStyle(
              color: color, fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ),
      title: Text(
        '${order.symbol}  ·  ${order.quantity} @ ${Money.format(order.pricePaise)}',
        style: AppText.numeric,
      ),
      subtitle: Text(formatTimestamp(order.executedAt)),
      trailing: Text(
        Money.format(order.valuePaise),
        style: AppText.numeric.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
