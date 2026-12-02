import 'package:horsepower/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Glowing outlined panel with an optional icon + title header.
class PanelCard extends StatelessWidget {
  const PanelCard({
    required this.child,
    this.icon,
    this.title,
    this.accent,
    super.key,
  });

  final Widget child;
  final IconData? icon;
  final String? title;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ?? AppColors.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(AppRadius.panel),
        border: Border.all(
          color: accent == null
              ? AppColors.outline
              : color.withValues(alpha: 0.6),
        ),
        boxShadow: neonGlow(color, alpha: 0.18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: AppColors.primary, size: 20),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Expanded(
                    child: Text(
                      title!,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            child,
          ],
        ),
      ),
    );
  }
}
