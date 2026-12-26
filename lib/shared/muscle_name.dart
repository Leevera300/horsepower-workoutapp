import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';

String muscleName(AppLocalizations l, MuscleGroup m) => switch (m) {
  MuscleGroup.chest => l.chest,
  MuscleGroup.back => l.back,
  MuscleGroup.shoulders => l.shoulders,
  MuscleGroup.biceps => l.biceps,
  MuscleGroup.triceps => l.triceps,
  MuscleGroup.quads => l.quads,
  MuscleGroup.hamstrings => l.hamstrings,
  MuscleGroup.glutes => l.glutes,
  MuscleGroup.calves => l.calves,
  MuscleGroup.core => l.core,
  MuscleGroup.cardio => l.muscleCardio,
};
