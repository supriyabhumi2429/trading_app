import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import '../../core/stocks.dart';
import '../../data/models/trade_order.dart';
import '../../state/order_validator.dart';
import '../../state/portfolio_controller.dart';
import '../../widgets/key_value_row.dart';
import 'order_confirmation_screen.dart';

/// Buy/Sell ticket for a simulated market order.
///
/// LTP, order value and every validation message are recomputed live as
/// ticks arrive, as the quantity is typed, and as the wallet changes.
class OrderTicketScreen extends StatefulWidget {
  const OrderTicketScreen({
    super.key,
    required this.symbol,
    this.initialSide = OrderSide.buy,
  });

  final String symbol;
  final OrderSide initialSide;

  static Future<void> open(
    BuildContext context,
    String symbol, {
    OrderSide side = OrderSide.buy,
  }) {
    return Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => OrderTicketScreen(symbol: symbol, initialSide: side),
    ));
  }

  @override
  State<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends State<OrderTicketScreen> {
  late String _symbol = widget.symbol;
  late OrderSide _side = widget.initialSide;
  final TextEditingController _quantity = TextEditingController(text: '1');
  String? _submitError;
  bool _submitting = false;

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  void _submit(int quantity) {
    if (_submitting) return;
    final portfolio = AppScope.of(context).portfolio;
    try {
      // Executes at the LTP displayed at this exact moment.
      final order = portfolio.placeOrder(
          symbol: _symbol, side: _side, quantity: quantity);
      setState(() => _submitting = true);
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => OrderConfirmationScreen(order: order),
      ));
    } on OrderRejected catch (e) {
      setState(() => _submitError = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final quote = deps.prices.quote(_symbol);
    final portfolio = deps.portfolio;
    return Scaffold(
      appBar: AppBar(title: const Text('Order ticket')),
      body: ListenableBuilder(
        listenable: Listenable.merge([quote, portfolio, _quantity]),
        builder: (context, _) {
          final q = quote.value;
          final balance = portfolio.balancePaise;
          final held = portfolio.heldQuantity(_symbol);
          final input = OrderValidator.parseQuantity(_quantity.text);
          final quantity = input.quantity;
          final error = input.error ??
              OrderValidator.validate(
                side: _side,
                quantity: quantity!,
                pricePaise: q.ltp,
                balancePaise: balance,
                heldQuantity: held,
              );
          final orderValue = quantity == null ? null : quantity * q.ltp;
          final sideColor =
              _side == OrderSide.buy ? AppColors.up : AppColors.down;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _Header(
                symbol: _symbol,
                ltp: q.ltp,
                change: q.change,
                changeBasisPoints: q.changeBasisPoints,
                onSymbolChanged: (s) => setState(() {
                  _symbol = s;
                  _submitError = null;
                }),
              ),
              const SizedBox(height: 20),
              SegmentedButton<OrderSide>(
                segments: const [
                  ButtonSegment(value: OrderSide.buy, label: Text('BUY')),
                  ButtonSegment(value: OrderSide.sell, label: Text('SELL')),
                ],
                selected: {_side},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() {
                  _side = s.first;
                  _submitError = null;
                }),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _quantity,
                keyboardType: const TextInputType.numberWithOptions(
                    signed: true, decimal: true),
                style: AppText.numeric.copyWith(fontSize: 18),
                decoration: InputDecoration(
                  labelText: 'Quantity',
                  border: const OutlineInputBorder(),
                  errorText: error,
                  errorMaxLines: 3,
                  helperText: _side == OrderSide.sell
                      ? 'You hold $held'
                      : 'Market order, executes at LTP',
                ),
                onChanged: (_) {
                  if (_submitError != null) {
                    setState(() => _submitError = null);
                  }
                },
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    children: [
                      KeyValueRow(label: 'LTP', value: Money.format(q.ltp)),
                      KeyValueRow(
                        label: 'Order value (qty × LTP)',
                        value: orderValue == null
                            ? '—'
                            : Money.format(orderValue),
                        emphasize: true,
                      ),
                      KeyValueRow(
                        label: 'Available balance',
                        value: Money.format(balance),
                      ),
                      KeyValueRow(label: 'Quantity held', value: '$held'),
                    ],
                  ),
                ),
              ),
              if (_submitError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _submitError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: error == null && !_submitting
                    ? () => _submit(quantity!)
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: sideColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text('${_side.label} $_symbol'),
              ),
              const SizedBox(height: 12),
              const Text(
                'Simulated order. Executes at the live LTP at the moment you '
                'submit.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.symbol,
    required this.ltp,
    required this.change,
    required this.changeBasisPoints,
    required this.onSymbolChanged,
  });

  final String symbol;
  final int ltp;
  final int change;
  final int changeBasisPoints;
  final ValueChanged<String> onSymbolChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButton<String>(
                value: symbol,
                underline: const SizedBox.shrink(),
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
                items: [
                  for (final s in kStocks)
                    DropdownMenuItem(value: s.symbol, child: Text(s.symbol)),
                ],
                onChanged: (s) {
                  if (s != null && s != symbol) onSymbolChanged(s);
                },
              ),
              Text(
                kStocksBySymbol[symbol]!.name,
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              Money.format(ltp),
              style: AppText.numeric
                  .copyWith(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            Text(
              '${Money.signed(change)} (${Money.percent(changeBasisPoints)})',
              style: AppText.numeric.copyWith(color: AppColors.forSign(change)),
            ),
          ],
        ),
      ],
    );
  }
}
