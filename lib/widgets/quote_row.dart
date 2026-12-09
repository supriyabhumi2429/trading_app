import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import '../core/config.dart';
import '../core/money.dart';
import '../core/stocks.dart';
import '../data/models/quote.dart';

/// One live price row: symbol, LTP, change and change %, with a brief
/// green/red flash when the price moves.
///
/// The row is bound to its [symbol]'s own notifier, so:
/// * a tick rebuilds only this row (others are untouched);
/// * when rows are reordered (keyed by symbol) each row keeps listening to
///   the right stock, so no stale price can appear on the wrong row;
/// * when the row is removed it unsubscribes and stops receiving updates.
class QuoteRow extends StatefulWidget {
  const QuoteRow({
    super.key,
    required this.symbol,
    this.onTap,
    this.trailing,
  });

  static const double height = 60;

  final String symbol;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  State<QuoteRow> createState() => _QuoteRowState();
}

class _QuoteRowState extends State<QuoteRow>
    with SingleTickerProviderStateMixin {
  // Starts completed (value 1) so nothing flashes on first build.
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: AppConfig.flashDuration,
    value: 1,
  );
  ValueListenable<Quote>? _quote;
  Listenable? _repaint;
  Color _flashColor = AppColors.up;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bind();
  }

  @override
  void didUpdateWidget(QuoteRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.symbol != widget.symbol) _bind();
  }

  void _bind() {
    final next = AppScope.of(context).prices.quote(widget.symbol);
    if (identical(next, _quote)) return;
    _quote?.removeListener(_onQuote);
    _quote = next..addListener(_onQuote);
    _repaint = Listenable.merge([next, _flash]);
  }

  void _onQuote() {
    switch (_quote!.value.direction) {
      case TickDirection.up:
        _flashColor = AppColors.up;
      case TickDirection.down:
        _flashColor = AppColors.down;
      case TickDirection.none:
        return;
    }
    _flash.forward(from: 0);
  }

  @override
  void dispose() {
    _quote?.removeListener(_onQuote);
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = kStocksBySymbol[widget.symbol]!;
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    return RepaintBoundary(
      child: InkWell(
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _repaint!,
          builder: (context, _) {
            final quote = _quote!.value;
            final t = _flash.value;
            return Container(
              height: QuoteRow.height,
              color: _flashColor.withValues(alpha: 0.22 * (1 - t)),
              padding: const EdgeInsets.only(left: 16, right: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          info.symbol,
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          info.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Money.format(quote.ltp),
                        style: AppText.numeric.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color.lerp(_flashColor, onSurface, t),
                        ),
                      ),
                      Text(
                        '${Money.signed(quote.change)}  '
                        '(${Money.percent(quote.changeBasisPoints)})',
                        style: AppText.numeric.copyWith(
                          fontSize: 12,
                          color: AppColors.forSign(quote.change),
                        ),
                      ),
                    ],
                  ),
                  if (widget.trailing != null) widget.trailing!,
                  if (widget.trailing == null) const SizedBox(width: 8),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
