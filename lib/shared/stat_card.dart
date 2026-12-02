import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:material_ui/material_ui.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    required this.icon,
    required this.name,
    required this.score,
    required this.division,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String name;
  final int score;
  final Division division;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final color = AppColors.division(division);
    final radius = BorderRadius.circular(AppRadius.panel);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: radius,
        border: Border.all(color: color.withValues(alpha: 0.7)),
        boxShadow: neonGlow(color, alpha: 0.15),
      ),
      // Transparent Material so the InkWell ripple paints above the panel fill.
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(icon, color: AppColors.text, size: 28),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: theme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '$score',
                          style: theme.displaySmall,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 56),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DivisionBadge(division),
                      Text(
                        divisionName(AppLocalizations.of(context), division),
                        style: theme.labelSmall?.copyWith(color: color),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
