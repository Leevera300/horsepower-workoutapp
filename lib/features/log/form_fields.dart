import 'package:horsepower/app/theme.dart';
import 'package:horsepower/features/log/input_limits.dart';
import 'package:horsepower/features/log/log_draft.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';

InputDecoration formDecoration({
  bool error = false,
  String? hint,
  String? suffix,
  EdgeInsetsGeometry? padding,
}) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.control),
    borderSide: BorderSide(color: color),
  );
  return InputDecoration(
    filled: true,
    fillColor: AppColors.panel,
    isDense: true,
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textMuted),
    suffixText: suffix,
    contentPadding: padding,
    border: border(AppColors.outline),
    enabledBorder: border(error ? AppColors.warning : AppColors.outline),
    focusedBorder: border(error ? AppColors.warning : AppColors.primary),
  );
}

String inputErrorText(AppLocalizations l, InputError e) => switch (e) {
  InputError.weight => l.logErrorWeight(maxWeightKg),
  InputError.reps => l.logErrorReps(maxReps),
  InputError.seconds => l.logErrorSeconds(maxHoldHours * 3600, maxHoldHours),
  InputError.time => l.logErrorTime(maxDurationHours),
  InputError.distance => l.logErrorDistance(maxDistanceKm),
  InputError.duration => l.logErrorDuration(maxDurationHours),
  InputError.pace => l.logErrorPace(formatDuration(minRunPaceSecondsPerKm)),
  InputError.emptyExercise => l.logErrorEmptyExercise,
};

class FormError extends StatelessWidget {
  const FormError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs),
    child: Semantics(
      liveRegion: true,
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: AppColors.warning),
      ),
    ),
  );
}
