import 'package:horsepower/app/theme.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:material_ui/material_ui.dart';

class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({
    required this.options,
    required this.selected,
    required this.onChanged,
    this.icons,
    this.dots,
    this.dotLabel,
    super.key,
  });

  final List<(T value, String label)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  /// Optional leading icon per option, same length as [options].
  final List<IconData>? icons;

  /// Marks an option with a small dot, same length as [options].
  final List<bool>? dots;

  /// What the dot means, for screen readers.
  final String? dotLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _pill(
              context,
              options[i].$1,
              options[i].$2,
              icons?[i],
              dot: dots?[i] ?? false,
            ),
          ),
        ],
      ],
    );
  }

  Widget _pill(
    BuildContext context,
    T value,
    String label,
    IconData? icon, {
    required bool dot,
  }) {
    final on = value == selected;
    final radius = BorderRadius.circular(AppRadius.control);
    final text = Text(
      label,
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: on ? AppColors.text : AppColors.textMuted,
        fontWeight: on ? FontWeight.w800 : FontWeight.w600,
      ),
    );
    return Semantics(
      button: true,
      selected: on,
      excludeSemantics: true,
      label: label,
      value: dot ? dotLabel : null,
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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      size: 18,
                      color: on ? AppColors.text : AppColors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Flexible(child: text),
                  if (dot) ...[
                    const SizedBox(width: AppSpacing.xs),
                    const Icon(
                      Icons.circle,
                      key: Key('tabDot'),
                      size: 7,
                      color: AppColors.primary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
