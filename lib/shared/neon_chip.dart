import 'package:horsepower/app/theme.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:material_ui/material_ui.dart';

/// A selectable pill, glowing when selected.
class NeonChip extends StatelessWidget {
  const NeonChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: NeonFrame(
        accent: selected ? AppColors.primary : AppColors.outline,
        fill: selected ? AppColors.primaryDim : AppColors.panel,
        radius: AppRadius.control,
        strokeWidth: selected ? 1.5 : 1,
        glowAlpha: 0.4,
        glow: selected,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.control),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontSize: 13,
                      color: AppColors.text,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
