import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/config.dart';
import '../../core/stocks.dart';

Future<void> showTickRateSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => const TickRateSheet(),
  );
}

/// Debug control for the mock feed's tick rate (to demo realistic vs. stress
/// load).
class TickRateSheet extends StatelessWidget {
  const TickRateSheet({super.key});

  static String _format(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    const options = AppConfig.tickRateOptions;
    return SafeArea(
      child: ValueListenableBuilder<double>(
        valueListenable: feed.ticksPerSecondPerStock,
        builder: (context, rate, _) {
          final index = options.indexOf(rate).clamp(0, options.length - 1);
          final total = rate * kStocks.length;
          final stress = rate >= 5;
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mock feed tick rate',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  '${_format(rate)} ticks/sec per stock  ·  '
                  '${_format(total)} ticks/sec overall',
                  style: AppText.numeric,
                ),
                Slider(
                  value: index.toDouble(),
                  min: 0,
                  max: (options.length - 1).toDouble(),
                  divisions: options.length - 1,
                  label: '${_format(options[index])}/s',
                  onChanged: (v) => feed.setTickRate(options[v.round()]),
                ),
                Text(
                  stress
                      ? 'Stress level: UI updates are coalesced to one per '
                          'frame, so it stays smooth.'
                      : 'Realistic level.',
                  style: TextStyle(
                    color: stress ? AppColors.down : AppColors.muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
