import 'package:horsepower/domain/suggestion.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/exercise_name.dart';

String focusTitle(AppLocalizations l, WorkoutFocus f) => switch (f) {
  WorkoutFocus.leg => l.focusTitleLeg,
  WorkoutFocus.pull => l.focusTitlePull,
  WorkoutFocus.push => l.focusTitlePush,
  WorkoutFocus.cardio => l.focusTitleCardio,
  WorkoutFocus.lowerBody => l.focusTitleLowerBody,
  WorkoutFocus.balanced => l.focusTitleBalanced,
};

/// Why, and below it what to do.
String focusBody(AppLocalizations l, Suggestion s, {required bool first}) {
  final why = first
      ? l.focusBodyFirst
      : switch (s.focus) {
          WorkoutFocus.leg => l.focusBodyLeg,
          WorkoutFocus.pull => l.focusBodyPull,
          WorkoutFocus.push => l.focusBodyPush,
          WorkoutFocus.cardio => l.focusBodyCardio,
          WorkoutFocus.lowerBody => l.focusBodyLowerBody,
          WorkoutFocus.balanced => l.focusBodyBalanced,
        };
  if (s.exerciseIds.isEmpty) return why;
  if (s.focus == WorkoutFocus.cardio) return '$why\n${l.focusTryRun}';
  final names = [for (final id in s.exerciseIds) exerciseName(l, id)];
  return '$why\n${l.focusTry(names.join(', '))}';
}
