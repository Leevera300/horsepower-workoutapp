import 'package:horsepower/domain/enums.dart';
import 'package:material_ui/material_ui.dart';

/// Neon Pulse tokens, read from docs/mockups/v2*.webp.
class AppColors {
  static const bg = Color(0xFF070A1C);
  static const panel = Color(0xFF0E1430);
  static const panelRaised = Color(0xFF161D3D);
  static const primary = Color(0xFF2BE4F5);
  static const secondary = Color(0xFFA35BFF);
  static const medalGold = Color(0xFFFFC53D);
  static const success = Color(0xFF3DDC97);
  static const warning = Color(0xFFFF6B57);
  static const text = Color(0xFFF2F5FF);
  static const textMuted = Color(0xFF9AA3C7);
  static const outline = Color(0xFF2C3A70);
  static const primaryDim = Color(0xFF0B4A63);

  static Color division(Division d) => switch (d) {
    Division.rookie => const Color(0xFFA3ABBD),
    Division.bronze => const Color(0xFFE08A52),
    Division.silver => const Color(0xFFC9D3E0),
    Division.gold => const Color(0xFFFFC53D),
    Division.platinum => const Color(0xFFC15CFF),
    Division.diamond => const Color(0xFF3D8BFF),
    Division.elite => const Color(0xFF8F86FF),
    Division.legend => const Color(0xFFFF4FD8),
  };
}

class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class AppRadius {
  static const double panel = 16;
  static const double control = 12;
}

/// A single soft glow, cheap on purpose (no shaders).
List<BoxShadow> neonGlow(Color color, {double alpha = 0.35}) => [
  BoxShadow(color: color.withValues(alpha: alpha), blurRadius: 12),
];

const _tabular = [FontFeature.tabularFigures()];

// Platform fonts only: SF Pro with Apple SD Gothic Neo as the Korean fallback.
const _textTheme = TextTheme(
  displayLarge: TextStyle(
    fontSize: 56,
    fontWeight: FontWeight.w800,
    fontFeatures: _tabular,
  ),
  displayMedium: TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w800,
    fontFeatures: _tabular,
  ),
  displaySmall: TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    fontFeatures: _tabular,
  ),
  headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
  headlineSmall: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
  titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
  bodyMedium: TextStyle(fontSize: 14, height: 1.35),
  bodySmall: TextStyle(fontSize: 12, height: 1.3),
  labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
  labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
  labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
);

final ThemeData appTheme = _build();

ThemeData _build() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.bg,
      secondary: AppColors.secondary,
      surface: AppColors.panel,
      onSurface: AppColors.text,
      error: AppColors.warning,
      outline: AppColors.outline,
    ),
  );
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.control),
  );
  const padding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
  return base.copyWith(
    textTheme: base.textTheme
        .merge(_textTheme)
        .apply(bodyColor: AppColors.text, displayColor: AppColors.text),
    dividerColor: AppColors.outline,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      titleTextStyle: _textTheme.headlineSmall!.copyWith(color: AppColors.text),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.panel,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.textMuted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => _textTheme.labelMedium!.copyWith(
          color: s.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.textMuted,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        padding: padding,
        textStyle: _textTheme.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        padding: padding,
        textStyle: _textTheme.labelLarge,
        foregroundColor: AppColors.text,
        side: const BorderSide(color: AppColors.outline),
      ),
    ),
  );
}
