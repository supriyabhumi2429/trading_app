import 'package:flutter/material.dart';

abstract final class AppColors {
  static const Color up = Color(0xFF22C55E);
  static const Color down = Color(0xFFEF4444);
  static const Color muted = Color(0xFF94A3B8);
  static const Color background = Color(0xFF0B0F14);
  static const Color card = Color(0xFF131A22);

  static Color forSign(int value) =>
      value > 0 ? up : (value < 0 ? down : muted);
}

abstract final class AppText {
  /// Fixed-width digits so prices don't jiggle sideways as they tick.
  static const TextStyle numeric = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF3B82F6),
    brightness: Brightness.dark,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      centerTitle: false,
    ),
    cardTheme: const CardThemeData(color: AppColors.card, elevation: 0),
    dividerTheme: const DividerThemeData(
      space: 1,
      thickness: 0.5,
      color: Color(0xFF1F2933),
    ),
    visualDensity: VisualDensity.compact,
  );
}
