import 'package:material_ui/material_ui.dart';

/// Ported 1:1 from src/constants/theme.js.
class AppColors {
  static const bg = Color(0xFF090B10);
  static const surface = Color(0xFF121722);
  static const surface2 = Color(0xFF1A2130);
  static const line = Color(0xFF2B3547);
  static const text = Color(0xFFF5F7FB);
  static const muted = Color(0xFFA9B2C3);
  static const accent = Color(0xFFF2B84B);
  static const accent2 = Color(0xFFE24D3E);
  static const success = Color(0xFF51D18A);
  static const info = Color(0xFF66A9FF);
  // theme.js has no separate medal colour; its accent is the gold.
  static const Color medalGold = accent;
}

final ThemeData appTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: AppColors.bg,
  colorScheme: const ColorScheme.dark(
    surface: AppColors.surface,
    primary: AppColors.accent,
    error: AppColors.accent2,
  ),
);
