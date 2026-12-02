import 'package:horsepower/app/theme.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class MedalBalancePill extends StatelessWidget {
  const MedalBalancePill({required this.balance, super.key});

  final int balance;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    return Semantics(
      label: AppLocalizations.of(context).medalBalance,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.panel,
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(color: AppColors.medalGold),
          boxShadow: neonGlow(AppColors.medalGold, alpha: 0.25),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.stars, color: AppColors.medalGold, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Text(
                NumberFormat.decimalPattern(locale).format(balance),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.medalGold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
