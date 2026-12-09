import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/data/storage/local_store.dart';
import 'package:trading_app/state/watchlist_controller.dart';

void main() {
  late LocalStore store;
  late WatchlistController controller;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await LocalStore.open();
    controller = WatchlistController(store);
  });

  test('first launch seeds a default watchlist', () {
    expect(controller.watchlists, hasLength(1));
    expect(controller.selected!.symbols, WatchlistController.defaultSymbols);
  });

  test('create, rename and delete', () {
    final w = controller.create('  Banks ');
    expect(w.name, 'Banks');
    expect(controller.selected!.id, w.id);

    controller.rename(w.id, 'PSU Banks');
    expect(controller.byId(w.id)!.name, 'PSU Banks');

    controller.delete(w.id);
    expect(controller.byId(w.id), isNull);
    expect(controller.watchlists, hasLength(1));
  });

  test('validates names', () {
    expect(controller.validateName('   '), isNotNull);
    expect(controller.validateName('my watchlist'), contains('already exists'));
    expect(controller.validateName('x' * 31), isNotNull);
    expect(controller.validateName('Tech'), isNull);
    final id = controller.selected!.id;
    expect(controller.validateName('My Watchlist', excludingId: id), isNull);
  });

  test('add skips duplicates and unknown symbols; move and remove', () {
    final id = controller.create('Test').id;
    controller.addSymbols(id, ['SBIN', 'ITC', 'SBIN', 'NOPE', 'LT']);
    expect(controller.byId(id)!.symbols, ['SBIN', 'ITC', 'LT']);

    controller.moveSymbol(id, 0, 2);
    expect(controller.byId(id)!.symbols, ['ITC', 'LT', 'SBIN']);

    controller.removeSymbol(id, 'LT');
    expect(controller.byId(id)!.symbols, ['ITC', 'SBIN']);

    controller.insertSymbol(id, 'LT', 1);
    expect(controller.byId(id)!.symbols, ['ITC', 'LT', 'SBIN']);
  });

  test('watchlists and order persist across restarts', () {
    final id = controller.create('Persisted').id;
    controller.addSymbols(id, ['AXISBANK', 'TCS']);
    controller.moveSymbol(id, 1, 0);

    final restored = WatchlistController(store);
    expect(restored.watchlists, hasLength(2));
    expect(restored.byId(id)!.symbols, ['TCS', 'AXISBANK']);
    expect(restored.selected!.id, id);
  });

  test('removed stock is gone after restart', () {
    final id = controller.selected!.id;
    controller.removeSymbol(id, 'TCS');
    expect(WatchlistController(store).byId(id)!.symbols, isNot(contains('TCS')));
  });

  test('deleting every watchlist persists (no re-seeding)', () {
    controller.delete(controller.selected!.id);
    expect(controller.selected, isNull);
    expect(WatchlistController(store).watchlists, isEmpty);
  });
}
