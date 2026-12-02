import 'package:horsepower/app/theme.dart';
import 'package:material_ui/material_ui.dart';

enum ChipStatus { trained, missed, neutral }

class StatusChip extends StatelessWidget {
  const StatusChip({required this.label, required this.status, super.key});

  final String label;
  final ChipStatus status;

  @override
  Widget build(BuildContext context) {
    final (border, text) = switch (status) {
      ChipStatus.trained => (AppColors.primary, AppColors.primary),
      ChipStatus.missed => (AppColors.warning, AppColors.warning),
      ChipStatus.neutral => (AppColors.outline, AppColors.textMuted),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: border.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 2,
        ),
        child: Text(
          label,
          maxLines: 1,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: text, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
