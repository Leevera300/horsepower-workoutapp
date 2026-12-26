import 'dart:math' as math;

import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/workout.dart';

/// What the progress of one exercise can be measured in. Weights are in kg,
/// distances in km, times in seconds and paces in seconds per km.
enum ProgressMetric {
  heaviest,

  /// Weight times repetitions. Unlike the volume of a workout it leaves the
  /// bodyweight out, so that small steps in weight show.
  volume,
  mostReps,
  totalReps,
  distance,
  pace,
  time,

  /// Of the user, not of an exercise; it shares the chart.
  bodyWeight;

  bool get lowerIsBetter => this == pace;
}

/// One workout on the chart.
class ProgressPoint {
  const ProgressPoint({
    required this.workoutId,
    required this.date,
    required this.value,
    required this.isBest,
    this.reps,
  });

  final String workoutId;
  final DateTime date;
  final double value;

  /// Better than every workout before it. Not the first, which had nothing to
  /// beat.
  final bool isBest;

  /// Of the heaviest set.
  final int? reps;
}

/// The metrics [history] has numbers for, the most telling first.
List<ProgressMetric> progressMetrics(List<Workout> history, String id) {
  final order = switch (exerciseById(id)?.tracking) {
    ExerciseTracking.distanceTime => const [
      ProgressMetric.distance,
      ProgressMetric.pace,
      ProgressMetric.time,
    ],
    ExerciseTracking.bodyweight => const [
      ProgressMetric.mostReps,
      ProgressMetric.totalReps,
      ProgressMetric.heaviest,
      ProgressMetric.time,
    ],
    _ => const [
      ProgressMetric.heaviest,
      ProgressMetric.volume,
      ProgressMetric.mostReps,
      ProgressMetric.totalReps,
    ],
  };
  final usable = [
    for (final m in order)
      if (exerciseProgress(history, id, m).isNotEmpty) m,
  ];
  // Reps say little next to a weight.
  if (usable.contains(ProgressMetric.volume)) {
    usable.removeWhere(
      const {ProgressMetric.mostReps, ProgressMetric.totalReps}.contains,
    );
  }
  // Time says little next to a distance, unless some workouts have no distance.
  if (exerciseProgress(history, id, ProgressMetric.distance).length ==
      exerciseProgress(history, id, ProgressMetric.time).length) {
    usable.remove(ProgressMetric.time);
  }
  return usable;
}

/// One point per workout with exercise [id], oldest first.
List<ProgressPoint> exerciseProgress(
  List<Workout> history,
  String id,
  ProgressMetric metric,
) {
  final ordered = [...history]
    ..sort((a, b) {
      var c = a.date.compareTo(b.date);
      if (c == 0) c = a.createdAt.compareTo(b.createdAt);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  final points = <ProgressPoint>[];
  double? best;
  for (final w in ordered) {
    final sets = [
      for (final e in w.exercises)
        if (e.exerciseId == id) ...e.sets,
    ];
    final (value, reps) = _measure(metric, sets);
    if (!value.isFinite || value <= 0) continue;
    // The margin absorbs what converting units leaves behind.
    final better =
        best != null &&
        (metric.lowerIsBetter ? value < best - 1e-6 : value > best + 1e-6);
    if (best == null || better) best = value;
    points.add(
      ProgressPoint(
        workoutId: w.id,
        date: w.date,
        value: value,
        isBest: better,
        reps: reps,
      ),
    );
  }
  return points;
}

(double, int?) _measure(ProgressMetric metric, List<WorkoutSet> sets) {
  double most(num? Function(WorkoutSet) of) =>
      sets.fold(0, (m, s) => math.max(m, (of(s) ?? 0).toDouble()));
  switch (metric) {
    case ProgressMetric.heaviest:
      WorkoutSet? top;
      for (final s in sets) {
        final kg = s.weightKg ?? 0;
        if (kg <= 0 || (s.reps ?? 0) < 1) continue;
        final topKg = top?.weightKg ?? 0;
        if (kg > topKg || (kg == topKg && s.reps! > top!.reps!)) top = s;
      }
      return (top?.weightKg ?? 0, top?.reps);
    case ProgressMetric.volume:
      return (
        sets.fold(0, (sum, s) => sum + (s.weightKg ?? 0) * (s.reps ?? 0)),
        null,
      );
    case ProgressMetric.mostReps:
      return (most((s) => s.reps), null);
    case ProgressMetric.totalReps:
      return (sets.fold(0, (sum, s) => sum + (s.reps ?? 0)), null);
    case ProgressMetric.distance:
      return (most((s) => s.distanceKm), null);
    case ProgressMetric.time:
      return (most((s) => s.durationSeconds), null);
    case ProgressMetric.pace:
      var km = 0.0;
      var seconds = 0;
      for (final s in sets) {
        if ((s.distanceKm ?? 0) <= 0 || (s.durationSeconds ?? 0) <= 0) continue;
        km += s.distanceKm!;
        seconds += s.durationSeconds!;
      }
      return (km > 0 ? seconds / km : 0, null);
    case ProgressMetric.bodyWeight:
      return (0, null);
  }
}

/// The exercises in [history], the most recently done first.
List<String> trainedExercises(List<Workout> history) {
  final last = <String, DateTime>{};
  for (final w in history) {
    for (final e in w.exercises) {
      final before = last[e.exerciseId];
      if (before == null || w.date.isAfter(before)) last[e.exerciseId] = w.date;
    }
  }
  return last.keys.toList()..sort((a, b) {
    final c = last[b]!.compareTo(last[a]!);
    return c != 0 ? c : a.compareTo(b);
  });
}
