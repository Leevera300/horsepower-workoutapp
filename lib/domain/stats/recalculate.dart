import 'dart:math' as math;

import 'package:horsepower/domain/calendar.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/personal_record.dart';
import 'package:horsepower/domain/records.dart';
import 'package:horsepower/domain/stats/formulas.dart';
import 'package:horsepower/domain/user_stats.dart';
import 'package:horsepower/domain/workout.dart';

/// Exercises with the body as load that also show strength in one of the three
/// lifts, and how much of the estimated one-repetition load carries over to it.
const Map<String, (StrengthLift, double)> _carryOver = {
  'push_up': (StrengthLift.bench, 1),
  'dip': (StrengthLift.bench, 0.8),
  'squat': (StrengthLift.squat, 0.6),
  'lunge': (StrengthLift.squat, 0.6),
  'bulgarian_split_squat': (StrengthLift.squat, 0.8),
  'pull_up': (StrengthLift.deadlift, 0.8),
  'chin_up': (StrengthLift.deadlift, 0.75),
};

/// All seven scores as of [today]. [records] are the events from
/// [replayRecords] over the same history.
UserStats recalculateStats(
  List<Workout> workouts,
  List<PersonalRecord> records,
  DateTime today,
  String id,
  DateTime computedAt,
) {
  final past = [
    for (final w in workouts)
      if (!w.date.isAfter(today)) w,
  ];
  final week = lastDays(past, today, 7);
  final best = currentRecords(records);
  double? pace(RecordType type, double km) {
    final record = best[type];
    return record == null ? null : record.value / 60 / km;
  }

  // Bodyweight training, with or without added weight, counts for strength
  // until a lift beats it.
  final equivalent = <StrengthLift, double>{};
  for (final workout in past) {
    for (final e in workout.exercises) {
      final carry = _carryOver[e.exerciseId];
      if (carry == null) continue;
      final (lift, factor) = carry;
      for (final s in e.sets) {
        final load = loadKg(
          exerciseById(e.exerciseId),
          s,
          workout.bodyweightKg,
        );
        equivalent[lift] = math.max(
          equivalent[lift] ?? 0,
          factor * estimateOneRepMax(load, s.reps ?? 0),
        );
      }
    }
  }
  double strengthOf(StrengthLift lift, RecordType type) =>
      math.max(best[type]?.value ?? 0, equivalent[lift] ?? 0);

  var weeklyKm = 0.0;
  var longestKm = 0.0;
  var cardioSeconds = 0;
  double? bestPace;
  var totalSets = 0;
  var totalReps = 0;
  for (final workout in past) {
    final inWeek = week.contains(workout);
    for (final e in workout.exercises) {
      final tracking = exerciseById(e.exerciseId)?.tracking;
      if (tracking == null) continue;
      for (final s in e.sets) {
        if (tracking != ExerciseTracking.distanceTime) {
          totalSets++;
          totalReps += math.max(0, s.reps ?? 0);
          continue;
        }
        cardioSeconds += math.max(0, s.durationSeconds ?? 0);
        final km = runningEquivalentKm(e.exerciseId, s);
        if (km <= 0) continue;
        if (inWeek) weeklyKm += km;
        longestKm = math.max(longestKm, km);
        final p = calculateRunningPace(km, s.durationSeconds);
        if (km >= 1 && p > 0 && p < (bestPace ?? double.infinity)) bestPace = p;
      }
    }
  }

  final setCounts = <MuscleGroup, double>{};
  for (final workout in week) {
    for (final e in workout.exercises) {
      final exercise = exerciseById(e.exerciseId);
      if (exercise == null) continue;
      final sets = exercise.tracking == ExerciseTracking.distanceTime
          ? 1
          : e.sets.length;
      for (final m in exercise.muscles) {
        final weight = exercise.secondaryMuscles.contains(m) ? 0.5 : 1.0;
        setCounts[m] = (setCounts[m] ?? 0) + sets * weight;
      }
    }
  }

  double volumeOf(List<Workout> list) =>
      list.fold(0, (sum, w) => sum + calculateWorkoutVolume(w));

  final strength = calculateStrengthStat(
    benchKg: strengthOf(StrengthLift.bench, RecordType.benchE1rm),
    squatKg: strengthOf(StrengthLift.squat, RecordType.squatE1rm),
    deadliftKg: strengthOf(StrengthLift.deadlift, RecordType.deadliftE1rm),
  );
  final cardio = calculateCardioStat(
    milePace: pace(RecordType.fastestMile, mileKm),
    fiveKPace: pace(RecordType.fastest5k, 5),
    bestPace: bestPace,
  );
  final endurance = calculateEnduranceStat(
    weeklyKm: weeklyKm,
    longestRunKm: math.max(longestKm, best[RecordType.longestRun]?.value ?? 0),
    totalCardioHours: cardioSeconds / 3600,
  );
  final consistency = calculateConsistencyStat(
    daysLast7: {for (final w in week) w.date}.length,
    currentStreak: currentStreak(past, today),
    workoutsLast30: lastDays(past, today, 30).length,
  );
  final volume = calculateVolumeStat(
    weeklyKg: volumeOf(week),
    totalKg: volumeOf(past),
    totalSets: totalSets,
    totalReps: totalReps,
  );
  final muscleBalance = calculateMuscleBalanceStat(setCounts);

  return UserStats(
    id: id,
    strength: strength.round(),
    cardio: cardio.round(),
    endurance: endurance.round(),
    consistency: consistency.round(),
    volume: volume.round(),
    muscleBalance: muscleBalance.round(),
    overall: calculateOverallStat(
      strength: strength,
      cardio: cardio,
      endurance: endurance,
      consistency: consistency,
      volume: volume,
      muscleBalance: muscleBalance,
    ).round(),
    computedAt: computedAt,
  );
}
