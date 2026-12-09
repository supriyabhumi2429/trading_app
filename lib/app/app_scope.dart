import 'package:flutter/widgets.dart';

import 'dependencies.dart';

/// Makes [AppDependencies] reachable from any widget.
///
/// The services never change identity, so widgets look them up without
/// registering a rebuild dependency; they listen to the specific
/// notifiers they need instead.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.deps, required super.child});

  final AppDependencies deps;

  static AppDependencies of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this widget');
    return scope!.deps;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      !identical(deps, oldWidget.deps);
}
