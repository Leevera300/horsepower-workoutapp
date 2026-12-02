import 'dart:math' as math;

import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

enum DivisionBadgeSize { small, large }

/// One language at a time, never "골드 (Gold)".
String divisionName(AppLocalizations l, Division d) => switch (d) {
  Division.rookie => l.rookie,
  Division.bronze => l.bronze,
  Division.silver => l.silver,
  Division.gold => l.gold,
  Division.platinum => l.platinum,
  Division.diamond => l.diamond,
  Division.elite => l.elite,
  Division.legend => l.legend,
};

// Symbols as in the mockups (Latin in Korean too), not UI text.
String _letter(Division d) => switch (d) {
  Division.rookie => 'R',
  Division.bronze => 'B',
  Division.silver => 'S',
  Division.gold => 'G',
  Division.platinum => 'P',
  Division.diamond => 'D',
  Division.elite => 'E',
  Division.legend => 'L',
};

class DivisionBadge extends StatelessWidget {
  const DivisionBadge(
    this.division, {
    this.size = DivisionBadgeSize.small,
    this.dimension,
    super.key,
  });

  final Division division;
  final DivisionBadgeSize size;

  /// Crest width and height in px, overriding [size]'s default (32 / 64).
  /// Never shows the name; the large size does.
  final double? dimension;

  @override
  Widget build(BuildContext context) {
    final name = divisionName(AppLocalizations.of(context), division);
    final color = AppColors.division(division);
    final large = size == DivisionBadgeSize.large && dimension == null;
    final box = dimension ?? (size == DivisionBadgeSize.large ? 64.0 : 32.0);
    final crest = SizedBox.square(
      dimension: box,
      child: CustomPaint(
        painter: CrestPainter(division, glow: box >= 40),
        child: Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: box * 0.02),
            child: Text(
              _letter(division),
              style: TextStyle(
                color: Colors.white,
                fontSize: box * 0.4,
                fontWeight: FontWeight.w900,
                height: 1,
                shadows: [
                  Shadow(color: Colors.black54, blurRadius: box * 0.06),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: large
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                crest,
                const SizedBox(height: AppSpacing.xs),
                Text(
                  name,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: color, fontWeight: FontWeight.w800),
                ),
              ],
            )
          : crest,
    );
  }
}

/// Hexagon crest with a metallic gradient, rim and bevel; Gold and Legend
/// carry wings.
class CrestPainter extends CustomPainter {
  CrestPainter(this.division, {this.glow = false});

  final Division division;
  final bool glow;

  static bool winged(Division d) => d == Division.gold || d == Division.legend;

  Path _hex(Offset c, double r) {
    final p = Path();
    for (var i = 0; i < 6; i++) {
      final a = (-90 + 60 * i) * math.pi / 180;
      final pt = Offset(c.dx + r * 0.9 * math.cos(a), c.dy + r * math.sin(a));
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  Path _wing(Offset c, double r, double w, int dir) {
    // Three feathers sweeping up and out from the crest side.
    Offset o(double x, double y) => Offset(c.dx + dir * x, c.dy + y);
    final x0 = r * 0.8;
    final p = Path()..moveTo(o(x0, -r * 0.1).dx, o(x0, -r * 0.1).dy);
    for (final (x, y) in [
      (w, -r * 0.95),
      (w * 0.86, -r * 0.55),
      (w, -r * 0.35),
      (w * 0.8, -r * 0.0),
      (w * 0.92, r * 0.1),
      (w * 0.7, r * 0.3),
    ]) {
      p.lineTo(o(x, y).dx, o(x, y).dy);
    }
    return p
      ..lineTo(o(x0, r * 0.3).dx, o(x0, r * 0.3).dy)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.height * 0.46;
    final color = AppColors.division(division);
    final dark = Color.lerp(color, Colors.black, 0.55)!;
    final rect = Offset.zero & size;
    final fill = Paint()..shader = AppColors.metal(division).createShader(rect);
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.height * 0.05
      ..strokeJoin = StrokeJoin.round
      ..color = dark;
    final hex = _hex(c, r);
    if (glow) {
      canvas.drawPath(
        hex,
        Paint()
          ..color = color.withValues(alpha: 0.55)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.height * 0.12),
      );
    }
    if (winged(division)) {
      for (final dir in [-1, 1]) {
        final w = _wing(c, r, size.width * 0.5, dir);
        canvas
          ..drawPath(w, fill)
          ..drawPath(w, rim..strokeWidth = size.height * 0.03);
      }
      rim.strokeWidth = size.height * 0.05;
    }
    canvas
      ..drawPath(hex, fill)
      ..drawPath(hex, rim)
      // Inner bevel line.
      ..drawPath(
        _hex(c, r * 0.76),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.height * 0.025
          ..color = Colors.white.withValues(alpha: 0.55),
      );
  }

  @override
  bool shouldRepaint(CrestPainter o) =>
      o.division != division || o.glow != glow;
}
