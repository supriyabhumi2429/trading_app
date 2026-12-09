# Mock Trader: Flutter Trading App

A simulated stock-trading app built in Flutter. It has multiple watchlists, a
live market overview, a Buy/Sell ticket with an in-memory wallet, and a
holdings view with live P&L. Everything is powered by an in-app mock
market-data feed (no backend).

Stocks: RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL,
AXISBANK.

> **Walkthrough video:** https://drive.google.com/file/d/1eqdZFsWHJi45aG6yC6YT2lUGlEWGWumh/view?usp=drive_link

## Run

Requires Flutter **stable** (tested with 3.50, Dart 3.14).

```bash
flutter pub get && flutter run
```

No extra setup. Runs on Android, iOS, Linux/macOS/Windows desktop and web
(for example `flutter run -d linux` or `flutter run -d chrome`).

Tests:

```bash
flutter test
```

## Features

| # | Feature | Where |
|---|---------|-------|
| 1 | **Watchlists**: create / rename / delete, add via a picker of the 10 stocks, drag to reorder, swipe or ✕ to remove (with Undo), live prices, persisted, tap a row to open the ticket | `lib/features/watchlist/` |
| 2 | **Live prices**: all 10 stocks with LTP, change, change %, green/red flash on every move, configurable tick rate with a live ticks/sec readout | `lib/features/markets/` |
| 3 | **Buy/Sell ticket**: side + quantity, live LTP and order value, balance check (buy), quantity-held check (sell), inline errors, executes at the LTP at the moment of submission, confirmation screen | `lib/features/ticket/` |
| 4 | **Holdings**: qty, avg cost, LTP, current value, P&L ₹ and %, live; summary at the top; sort by P&L (default, high to low), symbol or current value; empty state; tap a row to open the ticket | `lib/features/holdings/` |
| + | **Orders**: wallet balance and persisted order history, plus "Reset account" for demos | `lib/features/orders/` |

## Architecture

```
lib/
  main.dart                  bootstraps services, starts the feed
  app/                       composition root, theme, navigation shell
    dependencies.dart        builds every long-lived service once
    app_scope.dart           InheritedWidget exposing the services
  core/                      config, stock universe, money + date formatting
  data/
    models/                  immutable models (Quote, Watchlist, Holding, TradeOrder)
    feed/                    MarketFeed interface + MockMarketFeed
    storage/                 LocalStore (JSON over shared_preferences)
  state/                     PriceStore, WatchlistController, PortfolioController,
                             OrderValidator (pure rules)
  features/                  one folder per screen
  widgets/                   shared UI (QuoteRow with flash, EmptyState, …)
test/                        unit tests for money, validation, portfolio,
                             watchlists, feed/price store, plus a widget smoke test
```

State management uses only the Flutter SDK (`ChangeNotifier`,
`ValueNotifier`, `ListenableBuilder`), with no third-party state library. The
only dependency is `shared_preferences` for persistence.

### Data flow

```
MockMarketFeed ──ticks──▶ PriceStore ──per-symbol ValueNotifier──▶ QuoteRow / HoldingRow / Ticket
                              ▲
                              └── PortfolioController reads the LTP at submit time
```

### Mock market feed (`lib/data/feed/mock_market_feed.dart`)

* Each tick moves one randomly chosen stock by a Gaussian shock (~0.06% of
  price) with a slight pull back towards its previous close. Prices are
  snapped to the ₹0.05 tick size.
* A 20 ms scheduler emits exactly `elapsed × rate × 10` ticks, so throughput
  matches the configured rate regardless of timer jitter. Catch-up is capped
  at one second after a pause.
* **Tick rate is configurable.** Change the default in
  `lib/core/config.dart` (`defaultTicksPerSecondPerStock`), or at runtime via
  the speedometer icon on the **Markets** tab (0.5 to 20 ticks/sec per stock,
  that is up to 200 ticks/sec overall). The app bar shows the measured
  ticks/sec.
* The feed sits behind the `MarketFeed` interface and is the **single source
  of price data** for the whole app.

### Real-time performance under load

* **Per-symbol notifiers:** `PriceStore` holds one `ValueNotifier<Quote>` per
  stock. Widgets subscribe only to the symbols they display, so a tick for
  INFY rebuilds only INFY's cells. Lists themselves never rebuild on ticks.
* **Frame coalescing:** ticks arriving between two frames are merged
  (latest price wins) and published once per frame via
  `SchedulerBinding.scheduleFrameCallback`. At 200 ticks/sec the UI still
  does at most one update per symbol per frame.
* Unchanged prices are dropped (no rebuild, no flash).
* Rows are wrapped in `RepaintBoundary`, lists use fixed `itemExtent`, and
  numbers use tabular figures so digits don't shift as they change.
* `PriceStore` lives for the whole app, independent of screens, so prices are
  current when you navigate back.

### Correctness details

* **Reordering:** watchlist rows are keyed by symbol and each `QuoteRow` is
  bound to that symbol's notifier, so after a drag the price follows the
  stock and no stale tick can land on the wrong row. Removing a row disposes
  it and unsubscribes it.
* **Same stock in two watchlists** shows identical prices, because both rows
  read the same notifier.
* **Holdings sort by P&L** re-evaluates the order on each tick, but calls
  `setState` only when the order actually changes (for example a row crossing
  from loss to gain).
* **Summary = sum of rows:** the summary and the rows use the same integer
  formulas on the same notifier values within the same frame.

### Money and decimal handling

* All amounts are **integer paise** (`int`, 1 ₹ = 100 paise). Order value,
  balance, invested amount and P&L are exact integer arithmetic, so there is
  never any floating-point drift.
* A holding stores *total invested* rather than average price. The average is
  derived only for display. Selling uses the average-cost method: the average
  stays the same and the invested amount shrinks proportionally, rounded to
  the paisa.
* Percentages are computed as integer basis points and formatted without
  doubles.
* Amounts are displayed with Indian digit grouping (₹10,00,000.00).

### Validation and edge cases

* Quantity must be a positive whole number. Empty, fractional (`1.5`),
  negative, zero, non-numeric and absurdly large input all show an inline
  error and disable submit.
* Buy: order value must be ≤ wallet balance. Sell: quantity must be ≤
  quantity held.
* Validation runs live **and again at submission** against the exact LTP
  used for execution, so a price move between typing and tapping can never
  overdraw the wallet. Double-submits are blocked.
* Selling the full quantity removes the holding. A successful sell credits
  the wallet.
* Watchlist names are trimmed, required, max 30 characters, and unique
  (case-insensitive). Duplicate or unknown symbols are never added.
* Corrupt or unexpected stored data is ignored instead of crashing.

### Persistence

`shared_preferences`, as JSON under versioned keys:

* `watchlists.v1`: watchlists, their order and the selected watchlist
* `portfolio.v1`: wallet balance, holdings and order history (latest 500)

Starting wallet balance: ₹10,00,000 (use **Orders → ⋮ → Reset account** to
start over).

## Assumptions

* Market orders only; they fill instantly and in full at the displayed LTP.
* Change and change % are measured against a fixed "previous close" (the
  starting price).
* Tapping a holding opens the ticket with **Sell** preselected. Tapping a
  watchlist or market row opens it with **Buy** preselected. You can switch
  sides in the ticket.
