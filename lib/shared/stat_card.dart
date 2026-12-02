import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:horsepower/shared/neon_frame.dart';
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
    final radius = BorderRadius.circular(AppRadius.control);
    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < 140;
        Widget nameText(double size) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            name,
            style: theme.labelMedium?.copyWith(
              color: AppColors.text,
              fontSize: size,
            ),
            maxLines: 1,
          ),
        );
        Widget scoreText(double size) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '$score',
            style: theme.displaySmall?.copyWith(fontSize: size),
            maxLines: 1,
          ),
        );
        Widget crestColumn(double crest, double maxWidth, double nameSize) =>
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DivisionBadge(division, dimension: crest),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      divisionName(AppLocalizations.of(context), division),
                      style: theme.labelSmall?.copyWith(
                        color: color,
                        fontSize: nameSize,
                      ),
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            );
        return NeonFrame(
          accent: color,
          radius: AppRadius.control,
          glowAlpha: 0.22,
          // Transparent Material so the ripple paints above the panel fill.
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.all(narrow ? 6 : AppSpacing.md),
                child: narrow
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(icon, color: AppColors.text, size: 16),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: nameText(10),
                                ),
                              ),
                            ],
                          ),
                          Expanded(
                            child: Row(
                              children: [
                                Expanded(child: scoreText(26)),
                                crestColumn(26, 40, 9),
                              ],
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Icon(icon, color: AppColors.text, size: 28),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [nameText(12), scoreText(30)],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          crestColumn(32, 56, 11),
                        ],
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}
