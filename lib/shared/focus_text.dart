import 'package:horsepower/domain/suggestion.dart';
import 'package:horsepower/l10n/app_localizations.dart';

String focusTitle(AppLocalizations l, WorkoutFocus f) => switch (f) {
  WorkoutFocus.leg => l.focusTitleLeg,
  WorkoutFocus.pull => l.focusTitlePull,
  WorkoutFocus.push => l.focusTitlePush,
  WorkoutFocus.cardio => l.focusTitleCardio,
  WorkoutFocus.lowerBody => l.focusTitleLowerBody,
  WorkoutFocus.balanced => l.focusTitleBalanced,
};

String focusBody(AppLocalizations l, WorkoutFocus f) => switch (f) {
  WorkoutFocus.leg => l.focusBodyLeg,
  WorkoutFocus.pull => l.focusBodyPull,
  WorkoutFocus.push => l.focusBodyPush,
  WorkoutFocus.cardio => l.focusBodyCardio,
  WorkoutFocus.lowerBody => l.focusBodyLowerBody,
  WorkoutFocus.balanced => l.focusBodyBalanced,
};
