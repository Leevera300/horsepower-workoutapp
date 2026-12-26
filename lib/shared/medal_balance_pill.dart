import 'package:horsepower/app/theme.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class MedalBalancePill extends StatelessWidget {
  const MedalBalancePill({required this.balance, this.onTap, super.key});

  final int balance;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    return Semantics(
      label: AppLocalizations.of(context).medalBalance,
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFF0A0E26),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.medalGold.withValues(alpha: 0.35),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, AppSpacing.lg, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Gold coin.
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFFE08A),
                        AppColors.medalGold,
                        Color(0xFFB87A00),
                      ],
                    ),
                    boxShadow: neonGlow(AppColors.medalGold, alpha: 0.25),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(5),
                    child: Icon(Icons.star, color: Color(0xFF7A4B00), size: 18),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  NumberFormat.decimalPattern(locale).format(balance),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.medalGold,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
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
