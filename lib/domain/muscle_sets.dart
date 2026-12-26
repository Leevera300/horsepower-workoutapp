import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/workout.dart';

/// Sets where the group was the main mover, and sets where it only assisted.
/// For [MuscleGroup.cardio], `primary` counts sessions (workouts) instead.
typedef SetCount = ({int primary, int assisted});

/// Every muscle group, also the untrained ones; unknown exercises are ignored.
Map<MuscleGroup, SetCount> muscleSetCounts(Iterable<Workout> workouts) {
  final primary = {for (final m in MuscleGroup.values) m: 0};
  final assisted = {for (final m in MuscleGroup.values) m: 0};
  for (final workout in workouts) {
    var cardio = false;
    for (final e in workout.exercises) {
      final exercise = exerciseById(e.exerciseId);
      if (exercise == null || e.sets.isEmpty) continue;
      for (final m in exercise.muscles) {
        if (m == MuscleGroup.cardio) {
          cardio = true;
          continue;
        }
        final counts = exercise.secondaryMuscles.contains(m)
            ? assisted
            : primary;
        counts[m] = counts[m]! + e.sets.length;
      }
    }
    if (cardio) {
      primary[MuscleGroup.cardio] = primary[MuscleGroup.cardio]! + 1;
    }
  }
  return {
    for (final m in MuscleGroup.values)
      m: (primary: primary[m]!, assisted: assisted[m]!),
  };
}
