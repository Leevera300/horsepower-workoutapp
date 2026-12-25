import 'dart:math' as math;

import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/exercise.dart';
import 'package:horsepower/domain/workout.dart';

// Scores are uncapped and unrounded; recalculateStats rounds at the end.

/// Negative, NaN and infinite inputs count as zero.
double _safe(num? x) => x != null && x.isFinite && x > 0 ? x.toDouble() : 0;

Division getDivisionFromStat(int score) => Division.fromScore(score);

/// Null at Legend.
Division? getNextDivision(int score) => Division.fromScore(score).next;

double calculateOverallStat({
  required double strength,
  required double cardio,
  required double endurance,
  required double consistency,
  required double volume,
  required double muscleBalance,
}) =>
    _safe(strength) * 0.3 +
    _safe(cardio) * 0.2 +
    _safe(endurance) * 0.15 +
    _safe(consistency) * 0.15 +
    _safe(volume) * 0.1 +
    _safe(muscleBalance) * 0.1;

double calculateStrengthStat({
  double? benchKg,
  double? squatKg,
  double? deadliftKg,
}) =>
    (_safe(benchKg) * 0.28 + _safe(squatKg) * 0.22 + _safe(deadliftKg) * 0.2) /
    1.2;

/// Minutes per km, or 0 without both a distance and a time.
double calculateRunningPace(double? distanceKm, int? durationSeconds) {
  final km = _safe(distanceKm);
  return km == 0 ? 0 : _safe(durationSeconds) / 60 / km;
}

/// Paces in minutes per km; a missing one scores 0.
double calculateCardioStat({
  double? milePace,
  double? fiveKPace,
  double? bestPace,
}) {
  double score(double? pace) => _safe(pace) == 0 ? 0 : 360 / _safe(pace);
  return 0.35 * score(milePace) +
      0.35 * score(fiveKPace) +
      0.3 * score(bestPace);
}

double calculateEnduranceStat({
  double weeklyKm = 0,
  double longestRunKm = 0,
  double totalCardioHours = 0,
}) =>
    1.5 * _safe(weeklyKm) +
    2.5 * _safe(longestRunKm) +
    0.2 * _safe(totalCardioHours);

double calculateConsistencyStat({
  int daysLast7 = 0,
  int currentStreak = 0,
  int workoutsLast30 = 0,
}) => 8 * _safe(daysLast7) + _safe(currentStreak) + 1.5 * _safe(workoutsLast30);

/// Reps past this say more about endurance than about strength.
const _maxStrengthReps = 12;

/// The weight one repetition would allow, by Epley's formula.
double estimateOneRepMax(double weightKg, int reps) {
  if (reps <= 1) return reps == 1 ? _safe(weightKg) : 0;
  return _safe(weightKg) * (1 + math.min(reps, _maxStrengthReps) / 30);
}

/// What one repetition of [set] moves, in kg: the weight, or a share of
/// [bodyweightKg] while that is more. So a light weight never counts for less
/// than none.
double loadKg(Exercise? exercise, WorkoutSet set, double? bodyweightKg) =>
    math.max(
      _safe(set.weightKg),
      _safe(bodyweightKg) * (exercise?.bodyweightShare ?? 0),
    );

/// How much running one km of another kind of cardio is worth, roughly by the
/// energy it takes.
const Map<String, double> _runningShare = {
  'running': 1,
  'walking': 0.6,
  'cycling': 0.3,
  'rowing_machine': 0.9,
  'elliptical': 0.8,
  'swimming': 3.5,
};

/// Without a distance, time counts as an easy run.
const _easySecondsPerKm = 600;

/// The run that [set] of a cardio exercise is worth, in km.
double runningEquivalentKm(String exerciseId, WorkoutSet set) {
  final km = _safe(set.distanceKm);
  if (km > 0) return km * (_runningShare[exerciseId] ?? 1);
  return exerciseId == 'running'
      ? 0
      : _safe(set.durationSeconds) / _easySecondsPerKm;
}

/// Load times reps over all sets, in kg.
double calculateWorkoutVolume(
  Workout workout, {
  double fallbackBodyweightKg = 0,
}) {
  final bodyweight = workout.bodyweightKg ?? fallbackBodyweightKg;
  return [
    for (final e in workout.exercises)
      for (final s in e.sets)
        loadKg(exerciseById(e.exerciseId), s, bodyweight) * _safe(s.reps),
  ].fold(0, (a, b) => a + b);
}

double calculateVolumeStat({
  double weeklyKg = 0,
  double totalKg = 0,
  int totalSets = 0,
  int totalReps = 0,
}) =>
    _safe(weeklyKg) / 400 +
    _safe(totalKg) / 50000 +
    _safe(totalSets) / 100 +
    _safe(totalReps) / 2000;

/// Evenness of the set counts over all muscle groups (inverse Simpson index),
/// plus a bonus for the least trained group.
double calculateMuscleBalanceStat(Map<MuscleGroup, double> setCounts) {
  final counts = [for (final m in MuscleGroup.values) _safe(setCounts[m])];
  final sum = counts.fold<double>(0, (a, b) => a + b);
  if (sum == 0) return 0;
  final squares = counts.fold<double>(0, (a, b) => a + b * b);
  return 100 * (sum * sum / squares) / counts.length +
      2 * counts.reduce(math.min);
}
