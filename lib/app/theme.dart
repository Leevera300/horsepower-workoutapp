import 'package:horsepower/domain/enums.dart';
import 'package:material_ui/material_ui.dart';

/// Neon Pulse tokens, read from docs/mockups/v2*.webp.
class AppColors {
  static const bg = Color(0xFF060818);
  static const panel = Color(0xFF0B1030);
  static const panelRaised = Color(0xFF151C42);
  static const primary = Color(0xFF2BE4F5);
  static const secondary = Color(0xFF9B5CFF);
  static const medalGold = Color(0xFFFFC53D);
  static const success = Color(0xFF3DDC97);
  static const warning = Color(0xFFFF5C6C);
  static const text = Color(0xFFF2F5FF);
  static const textMuted = Color(0xFF9AA3C7);
  static const outline = Color(0xFF2C3A70);
  static const primaryDim = Color(0xFF0B4A63);
  static const musclePrimary = Color(0xFFFF4FD8);
  static const muscleSecondary = Color(0xFF8B6CFF);
  static const muscleUntrained = Color(0xFF6E79A8);

  /// Cyan to violet, the panel outline.
  static const panelBorder = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, secondary],
  );

  static Color division(Division d) => switch (d) {
    Division.rookie => const Color(0xFF8A93A8),
    Division.bronze => const Color(0xFFD9803F),
    Division.silver => const Color(0xFFB9D0F5),
    Division.gold => const Color(0xFFFFC53D),
    Division.platinum => const Color(0xFFA55BFF),
    Division.diamond => const Color(0xFF3D8BFF),
    Division.elite => const Color(0xFF6D6EFF),
    Division.legend => const Color(0xFFFF4FD8),
  };

  /// Metallic crest fill: light highlight, base, dark shade.
  static LinearGradient metal(Division d) {
    final c = division(d);
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(c, Colors.white, 0.6)!,
        c,
        Color.lerp(c, Colors.black, 0.5)!,
      ],
      stops: const [0, 0.5, 1],
    );
  }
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

/// Layered glow: tight and bright plus wide and soft.
List<BoxShadow> neonGlow(Color color, {double alpha = 0.35}) => [
  BoxShadow(
    color: color.withValues(alpha: (alpha * 1.4).clamp(0, 1)),
    blurRadius: 6,
  ),
  BoxShadow(color: color.withValues(alpha: alpha), blurRadius: 18),
  BoxShadow(color: color.withValues(alpha: alpha * 0.5), blurRadius: 36),
];

const _tabular = [FontFeature.tabularFigures()];

// Platform fonts only: SF Pro with Apple SD Gothic Neo as the Korean fallback.
const _textTheme = TextTheme(
  displayLarge: TextStyle(
    fontSize: 68,
    fontWeight: FontWeight.w900,
    fontFeatures: _tabular,
  ),
  displayMedium: TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w800,
    fontFeatures: _tabular,
  ),
  displaySmall: TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w900,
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
    // Flutter shrinks buttons in desktop browsers.
    visualDensity: VisualDensity.standard,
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
      height: 60,
      backgroundColor: Colors.transparent,
      elevation: 0,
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
          fontWeight: FontWeight.w700,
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
