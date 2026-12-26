import 'dart:math' as math;

import 'package:horsepower/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Score at the outer edge: 100, or the highest score rounded up to the next
/// 50, because stats are uncapped.
int radarMax(Iterable<int> scores) =>
    scores.fold(100, (m, s) => math.max(m, (s / 50).ceil() * 50));

/// Pointy-top hexagon; [scores] run clockwise from the top.
class RadarPainter extends CustomPainter {
  const RadarPainter(this.scores);

  final List<int> scores;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = math.min(size.height / 2, size.width / math.sqrt(3)) - 4;
    Path polygon(List<Offset> points) => Path()..addPolygon(points, true);
    Offset at(int i, double f) {
      final a = (-90 + 60 * i) * math.pi / 180;
      return c + Offset(math.cos(a), math.sin(a)) * (r * f);
    }

    List<Offset> ring(double f) => [for (var i = 0; i < 6; i++) at(i, f)];
    Paint line(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    final faint = line(AppColors.outline, 1);
    for (final f in [0.25, 0.5, 0.75]) {
      canvas.drawPath(polygon(ring(f)), faint);
    }
    for (final p in ring(1)) {
      canvas.drawLine(c, p, faint);
    }
    final outer = polygon(ring(1));
    canvas
      ..drawPath(
        outer,
        line(AppColors.secondary.withValues(alpha: 0.6), 4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..drawPath(outer, line(AppColors.secondary, 2));

    final max = radarMax(scores);
    final points = [for (var i = 0; i < 6; i++) at(i, scores[i] / max)];
    final shape = polygon(points);
    canvas
      ..drawPath(
        shape,
        Paint()..color = AppColors.primary.withValues(alpha: 0.4),
      )
      ..drawPath(shape, line(AppColors.primary, 2));
    for (final p in points) {
      canvas.drawCircle(p, 3, Paint()..color = AppColors.text);
    }
  }

  @override
  bool shouldRepaint(RadarPainter o) => o.scores.join() != scores.join();
}
