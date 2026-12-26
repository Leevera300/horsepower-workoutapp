import 'package:horsepower/app/theme.dart';
import 'package:material_ui/material_ui.dart';

class NeonProgressBar extends StatelessWidget {
  const NeonProgressBar({required this.value, this.color, super.key});

  final double value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return Semantics(
      value: '${(value.clamp(0, 1) * 100).round()}%',
      // Full width even under loose constraints, so the track always shows.
      child: SizedBox(
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFF1B2358),
            border: Border.all(color: c.withValues(alpha: 0.45), width: 1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: SizedBox(
            height: 12,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value.clamp(0, 1),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  gradient: LinearGradient(
                    colors: [c, Color.lerp(c, Colors.white, 0.15)!],
                  ),
                  boxShadow: neonGlow(c, alpha: 0.5),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
