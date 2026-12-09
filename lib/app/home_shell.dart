import 'package:flutter/material.dart';

import '../features/markets/markets_screen.dart';

/// App shell. More tabs are added as features land.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) => const MarketsScreen();
}
