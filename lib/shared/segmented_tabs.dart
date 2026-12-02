import 'package:horsepower/app/theme.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:material_ui/material_ui.dart';

class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({
    required this.options,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<(T value, String label)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: _pill(context, options[i].$1, options[i].$2)),
        ],
      ],
    );
  }

  Widget _pill(BuildContext context, T value, String label) {
    final on = value == selected;
    final radius = BorderRadius.circular(AppRadius.control);
    return Semantics(
      button: true,
      selected: on,
      excludeSemantics: true,
      label: label,
      onTap: () => onChanged(value),
      child: NeonFrame(
        accent: on ? AppColors.primary : AppColors.outline,
        fill: on ? AppColors.primaryDim : AppColors.bg,
        radius: AppRadius.control,
        strokeWidth: on ? 1.5 : 1,
        glowAlpha: 0.4,
        glow: on,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: () => onChanged(value),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.md,
                horizontal: AppSpacing.sm,
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: on ? AppColors.text : AppColors.textMuted,
                  fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
