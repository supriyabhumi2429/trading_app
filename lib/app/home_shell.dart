import 'package:flutter/material.dart';

import '../features/holdings/holdings_screen.dart';
import '../features/markets/markets_screen.dart';
import '../features/orders/orders_screen.dart';
import '../features/watchlist/watchlist_screen.dart';
import 'app_scope.dart';

/// Bottom-navigation shell. Tabs live in an [IndexedStack] so their scroll
/// position and state survive tab switches.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const _screens = <Widget>[
    WatchlistScreen(),
    MarketsScreen(),
    HoldingsScreen(),
    OrdersScreen(),
  ];

  static const _destinations = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.bookmark_border),
      selectedIcon: Icon(Icons.bookmark),
      label: 'Watchlist',
    ),
    NavigationDestination(
      icon: Icon(Icons.show_chart),
      label: 'Markets',
    ),
    NavigationDestination(
      icon: Icon(Icons.pie_chart_outline),
      selectedIcon: Icon(Icons.pie_chart),
      label: 'Holdings',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long),
      label: 'Orders',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final tab = AppScope.of(context).tab;
    return ValueListenableBuilder<int>(
      valueListenable: tab,
      builder: (context, index, _) => Scaffold(
        body: IndexedStack(index: index, children: _screens),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (i) => tab.value = i,
          destinations: _destinations,
        ),
      ),
    );
  }
}
