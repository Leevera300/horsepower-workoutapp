import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/suggestion.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/log/log_draft.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/focus_text.dart';

/// A workout another screen wants to start. The Log tab picks it up and clears
/// it.
final plannedWorkoutProvider = NotifierProvider<PlannedWorkout, Workout?>(
  PlannedWorkout.new,
);

class PlannedWorkout extends Notifier<Workout?> {
  @override
  Workout? build() => null;

  // A method, not a setter: it is called through `.notifier`.
  // ignore: use_setters_to_change_properties
  void plan(Workout? workout) => state = workout;
}

/// The latest earlier sets of an exercise; [workouts] are newest first.
({DateTime date, List<WorkoutSet> sets})? lastTime(
  List<Workout> workouts,
  String exerciseId,
) {
  for (final w in workouts) {
    for (final e in w.exercises) {
      if (e.exerciseId == exerciseId && e.sets.isNotEmpty) {
        return (date: w.date, sets: e.sets);
      }
    }
  }
  return null;
}

/// The suggestion as a workout to tick off, with the weights of last time.
Workout suggestedWorkout(WidgetRef ref, AppLocalizations l) {
  final suggestion = ref.read(suggestionProvider);
  final history = ref.read(workoutsProvider).value ?? const [];
  return Workout(
    id: '',
    name: focusTitle(l, suggestion.focus),
    date: ref.read(todayProvider),
    createdAt: ref.read(todayProvider),
    exercises: [
      for (final id in suggestion.exerciseIds)
        WorkoutExercise(
          id: '',
          exerciseId: id,
          sets: _planned(id, suggestion, history),
        ),
    ],
  );
}

List<WorkoutSet> _planned(
  String id,
  Suggestion suggestion,
  List<Workout> history,
) {
  final tracking = exerciseById(id)!.tracking;
  if (tracking == ExerciseTracking.distanceTime) {
    return const [WorkoutSet(id: '', durationSeconds: 20 * 60)];
  }
  final (:sets, :reps) = suggestion.sets;
  final weight = lastTime(history, id)?.sets.last.weightKg;
  return [
    for (var i = 0; i < sets; i++)
      if (isTimedHold(id))
        const WorkoutSet(id: '', durationSeconds: 30)
      else
        WorkoutSet(id: '', weightKg: weight, reps: reps),
  ];
}
