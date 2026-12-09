import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'dependencies.dart';
import 'home_shell.dart';
import 'theme.dart';

class TradingApp extends StatelessWidget {
  const TradingApp({super.key, required this.deps});

  final AppDependencies deps;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      deps: deps,
      child: MaterialApp(
        title: 'Mock Trader',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const HomeShell(),
      ),
    );
  }
}
