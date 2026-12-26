import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:horsepower/domain/date_only.dart';

part 'workout.freezed.dart';
part 'workout.g.dart';

@freezed
abstract class Workout with _$Workout {
  @Assert(
    'date.isUtc && date.hour == 0 && date.minute == 0 && date.second == 0',
    'date must be DateTime.utc(y, m, d)',
  )
  // Not const: the date assert calls getters.
  factory Workout({
    required String id,
    required String name,
    @DateOnlyConverter() required DateTime date,
    required DateTime createdAt,
    required List<WorkoutExercise> exercises,
    @Default('') String notes,
    // As of saving; decides a record's weight class and age group.
    double? bodyweightKg,
    int? age,
  }) = _Workout;

  factory Workout.fromJson(Map<String, dynamic> json) =>
      _$WorkoutFromJson(json);
}

@freezed
abstract class WorkoutExercise with _$WorkoutExercise {
  const factory WorkoutExercise({
    required String id,
    required String exerciseId,
    required List<WorkoutSet> sets,
  }) = _WorkoutExercise;

  factory WorkoutExercise.fromJson(Map<String, dynamic> json) =>
      _$WorkoutExerciseFromJson(json);
}

@freezed
abstract class WorkoutSet with _$WorkoutSet {
  const factory WorkoutSet({
    required String id,
    double? weightKg,
    int? reps,
    double? distanceKm,
    int? durationSeconds,
  }) = _WorkoutSet;

  factory WorkoutSet.fromJson(Map<String, dynamic> json) =>
      _$WorkoutSetFromJson(json);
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
