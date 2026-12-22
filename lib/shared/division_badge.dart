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
String divisionLetter(Division d) => switch (d) {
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
              divisionLetter(division),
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

  /// Leaf-shaped feather from [root] at [deg] above horizontal, outward by dir.
  (Path, Offset, Offset) _feather(
    Offset root,
    double deg,
    double len,
    int dir,
  ) {
    final a = deg * math.pi / 180;
    final d = Offset(dir * math.cos(a), -math.sin(a));
    final n = Offset(-d.dy, d.dx);
    final wd = len * 0.2;
    Offset at(double f, double side) => root + d * (len * f) + n * (wd * side);
    final tip = at(1, 0);
    final p = Path()
      ..moveTo(root.dx, root.dy)
      ..cubicTo(
        at(0.3, 1).dx,
        at(0.3, 1).dy,
        at(0.8, 1.1).dx,
        at(0.8, 1.1).dy,
        tip.dx,
        tip.dy,
      )
      ..cubicTo(
        at(0.8, -1.1).dx,
        at(0.8, -1.1).dy,
        at(0.3, -1).dx,
        at(0.3, -1).dy,
        root.dx,
        root.dy,
      )
      ..close();
    return (p, root, at(0.85, 0));
  }

  /// Four feathers fanning up and out, shortest at the bottom, drawn first.
  void _wing(
    Canvas canvas,
    Offset c,
    double r,
    double halfW,
    int dir,
    Paint fill,
    Paint rim,
    Paint quill,
  ) {
    final x0 = r * 0.7;
    final base = r * 1.15;
    for (final (deg, y, f) in [
      (20.0, 0.25, 0.75),
      (38.0, 0.05, 0.85),
      (55.0, -0.15, 0.93),
      (72.0, -0.35, 1.0),
    ]) {
      final root = Offset(c.dx + dir * x0, c.dy + y * r);
      final rad = deg * math.pi / 180;
      // Keep the tip inside the canvas width and below the top edge.
      final len = math.min(
        base * f,
        math.min((halfW - x0) / math.cos(rad), (root.dy - 1) / math.sin(rad)) *
            0.95,
      );
      final (path, from, to) = _feather(root, deg, len, dir);
      canvas
        ..drawPath(path, fill)
        ..drawPath(path, rim)
        ..drawLine(from, to, quill);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    // Winged crests get a smaller hex so the feathers have room outside it.
    final r = size.height * (winged(division) ? 0.36 : 0.46);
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
      final wingRim = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.height * 0.03
        ..strokeJoin = StrokeJoin.round
        ..color = dark;
      final quill = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.height * 0.015
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.4);
      for (final dir in [-1, 1]) {
        _wing(canvas, c, r, size.width * 0.5, dir, fill, wingRim, quill);
      }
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
