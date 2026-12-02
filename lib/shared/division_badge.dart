import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

enum DivisionBadgeSize { small, large }

/// One language at a time, never "골드 (Gold)".
String divisionName(AppLocalizations l, Division d) => switch (d) {
  Division.rookie => l.rookie,
  Division.bronze => l.bronze,
  Division.silver => l.silver,
  Division.gold => l.gold,
  Division.platinum => l.platinum,
  Division.diamond => l.diamond,
  Division.elite => l.elite,
  Division.legend => l.legend,
};

// Symbols as in the mockups (Latin in Korean too), not UI text.
String _letter(Division d) => switch (d) {
  Division.rookie => 'R',
  Division.bronze => 'B',
  Division.silver => 'S',
  Division.gold => 'G',
  Division.platinum => 'P',
  Division.diamond => 'D',
  Division.elite => 'E',
  Division.legend => 'L',
};

class DivisionBadge extends StatelessWidget {
  const DivisionBadge(
    this.division, {
    this.size = DivisionBadgeSize.small,
    super.key,
  });

  final Division division;
  final DivisionBadgeSize size;

  @override
  Widget build(BuildContext context) {
    final name = divisionName(AppLocalizations.of(context), division);
    final color = AppColors.division(division);
    final large = size == DivisionBadgeSize.large;
    final box = large ? 56.0 : 28.0;
    final badge = Container(
      width: box,
      height: box,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(box * 0.3),
        border: Border.all(color: color, width: large ? 2 : 1.5),
        boxShadow: large ? neonGlow(color, alpha: 0.4) : null,
      ),
      child: Text(
        _letter(division),
        style: TextStyle(
          color: color,
          fontSize: box * 0.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: large
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                badge,
                const SizedBox(height: AppSpacing.xs),
                Text(
                  name,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: color),
                ),
              ],
            )
          : badge,
    );
  }
}
