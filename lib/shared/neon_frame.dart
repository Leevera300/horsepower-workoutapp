import 'package:horsepower/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// The one neon panel look: fill, layered outer glow and a gradient stroke
/// (cyan to violet, or a single [accent]). Tune the glow here only.
class NeonFrame extends StatelessWidget {
  const NeonFrame({
    required this.child,
    this.accent,
    this.radius = AppRadius.panel,
    this.strokeWidth = 1.5,
    this.glowAlpha = 0.3,
    this.fill = AppColors.panel,
    this.glow = true,
    super.key,
  });

  final Widget child;

  /// Single-colour outline and glow; null means the cyan-violet gradient.
  final Color? accent;
  final double radius;
  final double strokeWidth;
  final double glowAlpha;
  final Color fill;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    final glowColor =
        accent ?? Color.lerp(AppColors.primary, AppColors.secondary, 0.35)!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: r,
        boxShadow: glow ? neonGlow(glowColor, alpha: glowAlpha) : null,
      ),
      child: CustomPaint(
        foregroundPainter: _FramePainter(accent, radius, strokeWidth),
        child: child,
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.accent, this.radius, this.width);

  final Color? accent;
  final double radius;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    if (accent == null) {
      paint.shader = AppColors.panelBorder.createShader(Offset.zero & size);
    } else {
      paint.color = accent!;
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius - width / 2)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_FramePainter o) =>
      o.accent != accent || o.radius != radius || o.width != width;
}
