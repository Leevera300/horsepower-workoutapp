// The stats.js functions whose rules live outside stats/, under their spec
// names.
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:horsepower/domain/personal_record.dart';
import 'package:horsepower/domain/records.dart';
import 'package:horsepower/domain/suggestion.dart';
import 'package:horsepower/domain/workout.dart';

Set<MuscleGroup> detectMusclesWorked(Iterable<WorkoutExercise> exercises) =>
    detectMuscles(exercises);

/// The records [workout] set on top of [history].
List<PersonalRecord> detectPersonalRecords(
  Workout workout,
  List<Workout> history, {
  required double fallbackBodyweightKg,
  required int fallbackAge,
}) => [
  for (final r in replayRecords(
    [...history.where((w) => w.id != workout.id), workout],
    fallbackBodyweightKg: fallbackBodyweightKg,
    fallbackAge: fallbackAge,
  ))
    if (r.workoutId == workout.id) r,
];

/// Medals for [workout] itself, without the weekly awards.
int calculateMedalsEarned(Workout workout, List<PersonalRecord> records) =>
    desiredAwards([workout], records)
        .where((a) => a.periodKey == workout.id)
        .fold(0, (sum, a) => sum + a.amount);

Suggestion getSuggestedWorkoutFocus(Set<MuscleGroup> trained) =>
    suggestFocus(trained);
