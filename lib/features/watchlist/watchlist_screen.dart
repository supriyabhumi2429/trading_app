import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/models/watchlist.dart';
import '../../state/watchlist_controller.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/quote_row.dart';
import '../ticket/order_ticket_screen.dart';
import 'stock_picker_sheet.dart';
import 'watchlist_name_dialog.dart';

enum _MenuAction { create, rename, delete }

/// Multiple watchlists: create / rename / delete, add via picker, drag to
/// reorder, swipe or tap ✕ to remove. Rebuilds only when watchlists change;
/// live prices are handled inside each [QuoteRow].
class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).watchlists;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final lists = controller.watchlists;
        final selected = controller.selected;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Watchlists'),
            actions: [
              if (selected != null)
                IconButton(
                  tooltip: 'Add stocks',
                  icon: const Icon(Icons.add),
                  onPressed: () => _addStocks(context, controller, selected),
                ),
              PopupMenuButton<_MenuAction>(
                tooltip: 'Watchlist actions',
                onSelected: (action) =>
                    _onMenu(context, controller, action, selected),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: _MenuAction.create,
                    child: Text('New watchlist'),
                  ),
                  if (selected != null) ...[
                    const PopupMenuItem(
                      value: _MenuAction.rename,
                      child: Text('Rename watchlist'),
                    ),
                    const PopupMenuItem(
                      value: _MenuAction.delete,
                      child: Text('Delete watchlist'),
                    ),
                  ],
                ],
              ),
            ],
            bottom: lists.isEmpty
                ? null
                : PreferredSize(
                    preferredSize: const Size.fromHeight(48),
                    child: _WatchlistTabs(
                      lists: lists,
                      selectedId: selected?.id,
                      onSelect: controller.select,
                      onCreate: () => _create(context, controller),
                    ),
                  ),
          ),
          body: _buildBody(context, controller, selected),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    WatchlistController controller,
    Watchlist? selected,
  ) {
    if (selected == null) {
      return EmptyState(
        icon: Icons.bookmark_add_outlined,
        title: 'No watchlists yet',
        message: 'Create a watchlist to start tracking stocks.',
        action: FilledButton.icon(
          onPressed: () => _create(context, controller),
          icon: const Icon(Icons.add),
          label: const Text('New watchlist'),
        ),
      );
    }
    if (selected.symbols.isEmpty) {
      return EmptyState(
        icon: Icons.playlist_add,
        title: '"${selected.name}" is empty',
        message: 'Add stocks to see their live prices here.',
        action: FilledButton.icon(
          onPressed: () => _addStocks(context, controller, selected),
          icon: const Icon(Icons.add),
          label: const Text('Add stocks'),
        ),
      );
    }
    return _WatchlistList(watchlist: selected, controller: controller);
  }

  static Future<void> _create(
      BuildContext context, WatchlistController controller) async {
    final name = await showWatchlistNameDialog(
      context,
      title: 'New watchlist',
      confirmLabel: 'Create',
      validator: (n) => controller.validateName(n),
    );
    if (name != null) controller.create(name);
  }

  static Future<void> _addStocks(BuildContext context,
      WatchlistController controller, Watchlist watchlist) async {
    final picked = await showStockPicker(
      context,
      alreadyAdded: watchlist.symbols.toSet(),
    );
    if (picked.isNotEmpty) controller.addSymbols(watchlist.id, picked);
  }

  static Future<void> _onMenu(
    BuildContext context,
    WatchlistController controller,
    _MenuAction action,
    Watchlist? selected,
  ) async {
    switch (action) {
      case _MenuAction.create:
        await _create(context, controller);
      case _MenuAction.rename:
        if (selected == null) return;
        final name = await showWatchlistNameDialog(
          context,
          title: 'Rename watchlist',
          confirmLabel: 'Rename',
          initialValue: selected.name,
          validator: (n) =>
              controller.validateName(n, excludingId: selected.id),
        );
        if (name != null) controller.rename(selected.id, name);
      case _MenuAction.delete:
        if (selected == null) return;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Delete watchlist?'),
            content: Text('"${selected.name}" will be permanently deleted.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.down),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (confirmed == true) controller.delete(selected.id);
    }
  }
}

class _WatchlistTabs extends StatelessWidget {
  const _WatchlistTabs({
    required this.lists,
    required this.selectedId,
    required this.onSelect,
    required this.onCreate,
  });

  final List<Watchlist> lists;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          for (final w in lists)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('${w.name} (${w.symbols.length})'),
                selected: w.id == selectedId,
                onSelected: (_) => onSelect(w.id),
              ),
            ),
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: const Text('New'),
            onPressed: onCreate,
          ),
        ],
      ),
    );
  }
}

class _WatchlistList extends StatelessWidget {
  const _WatchlistList({required this.watchlist, required this.controller});

  final Watchlist watchlist;
  final WatchlistController controller;

  void _remove(BuildContext context, String symbol, int index) {
    final id = watchlist.id;
    controller.removeSymbol(id, symbol);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('$symbol removed from ${watchlist.name}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => controller.insertSymbol(id, symbol, index),
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: watchlist.symbols.length,
      onReorder: (oldIndex, newIndex) {
        // ReorderableListView reports the index *before* removal.
        final target = newIndex > oldIndex ? newIndex - 1 : newIndex;
        controller.moveSymbol(watchlist.id, oldIndex, target);
      },
      itemBuilder: (context, index) {
        final symbol = watchlist.symbols[index];
        // Keyed by symbol: the row's state (and its price subscription)
        // moves with the stock when reordered.
        return Dismissible(
          key: ValueKey(symbol),
          direction: DismissDirection.endToStart,
          background: Container(
            color: AppColors.down.withValues(alpha: 0.3),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: const Icon(Icons.delete_outline),
          ),
          onDismissed: (_) => _remove(context, symbol, index),
          child: QuoteRow(
            symbol: symbol,
            onTap: () => OrderTicketScreen.open(context, symbol),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Remove $symbol',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => _remove(context, symbol, index),
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.drag_indicator, color: AppColors.muted),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
