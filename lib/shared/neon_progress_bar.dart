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
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.panelRaised,
          border: Border.all(color: AppColors.outline, width: 0.5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: SizedBox(
          height: 8,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: value.clamp(0, 1),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                gradient: LinearGradient(
                  colors: [c, Color.lerp(c, AppColors.secondary, 0.5)!],
                ),
                boxShadow: neonGlow(c, alpha: 0.4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
