import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import '../../data/models/holding.dart';
import '../../data/models/quote.dart';

/// One holding with live LTP, current value and P&L. Listens only to its own
/// symbol's price.
class HoldingRow extends StatelessWidget {
  const HoldingRow({super.key, required this.holding, this.onTap});

  static const double height = 76;

  final Holding holding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final quote = AppScope.of(context).prices.quote(holding.symbol);
    const muted = TextStyle(color: AppColors.muted, fontSize: 12);
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: ValueListenableBuilder<Quote>(
          valueListenable: quote,
          builder: (context, q, _) {
            final value = holding.currentValue(q.ltp);
            final pnl = holding.pnl(q.ltp);
            final color = AppColors.forSign(pnl);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          holding.symbol,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        _OneLine(
                          '${holding.quantity} × ${Money.format(holding.avgCostPaise)} avg',
                          style: AppText.numeric.merge(muted),
                        ),
                        _OneLine(
                          'Inv ${Money.format(holding.investedPaise)}',
                          style: AppText.numeric.merge(muted),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _OneLine(
                          'LTP ${Money.format(q.ltp)}',
                          style: AppText.numeric.merge(muted),
                        ),
                        _OneLine(
                          Money.format(value),
                          style: AppText.numeric
                              .copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _OneLine(
                          Money.signed(pnl),
                          style: AppText.numeric.copyWith(
                              fontWeight: FontWeight.w600, color: color),
                        ),
                        _OneLine(
                          Money.percent(holding.pnlBasisPoints(q.ltp)),
                          style: AppText.numeric
                              .copyWith(fontSize: 12, color: color),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OneLine extends StatelessWidget {
  const _OneLine(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: style,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.fade,
      );
}
