import 'package:flutter/foundation.dart';

import '../data/feed/market_feed.dart';
import '../data/feed/mock_market_feed.dart';
import '../data/storage/local_store.dart';
import '../state/portfolio_controller.dart';
import '../state/price_store.dart';
import '../state/watchlist_controller.dart';
import 'tabs.dart';

/// Composition root: builds every long-lived service once at startup.
class AppDependencies {
  AppDependencies._({
    required this.feed,
    required this.prices,
    required this.watchlists,
    required this.portfolio,
  });

  static Future<AppDependencies> create({
    LocalStore? store,
    MarketFeed? feed,
  }) async {
    final localStore = store ?? await LocalStore.open();
    final marketFeed = feed ?? MockMarketFeed();
    final prices = PriceStore(marketFeed);
    return AppDependencies._(
      feed: marketFeed,
      prices: prices,
      watchlists: WatchlistController(localStore),
      portfolio: PortfolioController(store: localStore, ltpOf: prices.ltp),
    );
  }

  final MarketFeed feed;
  final PriceStore prices;
  final WatchlistController watchlists;
  final PortfolioController portfolio;

  /// Selected bottom-navigation tab, so any screen can switch tabs.
  final ValueNotifier<int> tab = ValueNotifier(AppTab.watchlist);

  void dispose() {
    feed.dispose();
    prices.dispose();
    watchlists.dispose();
    portfolio.dispose();
    tab.dispose();
  }
}
