import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/app/dependencies.dart';
import 'package:trading_app/data/storage/local_store.dart';

void main() {
  testWidgets('app starts on the watchlist and shows empty holdings',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore(await SharedPreferences.getInstance());
    // Feed is not started, so prices stay static and no timers fire.
    final deps = await AppDependencies.create(store: store);

    await tester.pumpWidget(TradingApp(deps: deps));
    await tester.pumpAndSettle();

    expect(find.text('Watchlists'), findsOneWidget);
    expect(find.text('My Watchlist (4)'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pie_chart_outline));
    await tester.pumpAndSettle();
    expect(find.text('No holdings yet'), findsOneWidget);

    // Unmount before disposing services that widgets listen to.
    await tester.pumpWidget(const SizedBox.shrink());
    deps.dispose();
  });
}
