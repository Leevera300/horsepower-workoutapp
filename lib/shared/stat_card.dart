import 'dart:math' as math;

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

  /// How much the longest word of [name] has to shrink to fit [width].
  double _wordFit(BuildContext context, TextStyle style, double width) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var widest = 0.0;
    for (final word in name.split(' ')) {
      painter
        ..text = TextSpan(text: word, style: style)
        ..layout();
      widest = math.max(widest, painter.width);
    }
    painter.dispose();
    return widest <= width ? 1 : (width - 1) / widest;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final color = AppColors.division(division);
    final radius = BorderRadius.circular(AppRadius.control);
    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < 140;
        Widget nameText(double size) {
          final text = Text(
            name,
            style: theme.labelMedium?.copyWith(
              color: AppColors.text,
              fontSize: size,
            ),
            maxLines: narrow ? 1 : 2,
          );
          // Wide cards wrap long names so every label keeps the same size.
          return narrow
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: text,
                )
              // Shrinks rather than break a word in two.
              : LayoutBuilder(
                  builder: (context, room) => Text(
                    name,
                    style: text.style?.copyWith(
                      fontSize:
                          size * _wordFit(context, text.style!, room.maxWidth),
                    ),
                    maxLines: 2,
                  ),
                );
        }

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
                padding: narrow
                    ? const EdgeInsets.all(6)
                    : const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 10,
                      ),
                child: narrow
                    ? Row(
                        children: [
                          Icon(icon, color: AppColors.text, size: 22),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [nameText(11), scoreText(24)],
                            ),
                          ),
                          Container(
                            width: 1,
                            height: double.infinity,
                            margin: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 3,
                            ),
                            color: AppColors.outline.withValues(alpha: 0.5),
                          ),
                          crestColumn(24, 34, 9),
                        ],
                      )
                    : Row(
                        children: [
                          Icon(icon, color: AppColors.text, size: 26),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [nameText(12), scoreText(28)],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          crestColumn(32, 64, 11),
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
