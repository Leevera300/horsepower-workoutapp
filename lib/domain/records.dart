import 'package:horsepower/domain/calendar.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/personal_record.dart';
import 'package:horsepower/domain/stats/formulas.dart';
import 'package:horsepower/domain/workout.dart';

const mileKm = 1.609344;

/// How much of a distance has to be there to count as it.
const distanceTolerance = 0.995;

/// Absorbs floating-point noise in sums and unit conversions.
const _epsilon = 1e-9;

bool lowerIsBetter(RecordType type) =>
    type == RecordType.fastestMile || type == RecordType.fastest5k;

/// Whether [value] is a better record of [type] than [other].
bool beats(RecordType type, double value, double other) =>
    lowerIsBetter(type) ? value < other - _epsilon : value > other + _epsilon;

/// Replays the whole history and returns every improvement, oldest first.
/// The fallbacks are used for workouts saved without bodyweight or age.
///
/// With [asLogged] the workouts count in the order they were saved, whatever
/// their dates: what was a record at the moment of saving.
List<PersonalRecord> replayRecords(
  List<Workout> history, {
  required double fallbackBodyweightKg,
  required int fallbackAge,
  bool asLogged = false,
}) {
  final workouts = [...history]
    ..sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      final bySaving = a.createdAt.compareTo(b.createdAt);
      var c = asLogged ? bySaving : byDate;
      if (c == 0) c = asLogged ? byDate : bySaving;
      return c != 0 ? c : a.id.compareTo(b.id);
    });

  final events = <PersonalRecord>[];
  final current = <RecordType, PersonalRecord>{};
  DateTime? week;
  var weekKm = 0.0;
  var weekVolume = 0.0;
  DateTime? lastDay;
  var streak = 0;

  for (final workout in workouts) {
    final bodyweight = workout.bodyweightKg ?? fallbackBodyweightKg;

    void offer(
      RecordType type,
      double value, {
      String? setId,
      bool isEstimate = false,
      double? Function()? previous,
    }) {
      final best = current[type];
      if (value <= 0 || !value.isFinite) return;
      if (best != null && !beats(type, value, best.value)) return;
      final event = PersonalRecord(
        id: '${type.name}:${workout.id}',
        type: type,
        value: value,
        workoutId: workout.id,
        achievedOn: workout.date,
        bodyweightKg: bodyweight,
        weightClass: WeightClass.fromKg(bodyweight),
        ageGroup: AgeGroup.fromAge(workout.age ?? fallbackAge),
        previousValue: previous != null ? previous() : best?.value,
        setId: setId,
        isEstimate: isEstimate,
      );
      events.add(event);
      current[type] = event;
    }

    // A weekly record beaten again in the same week keeps the value from
    // before that week (null for a first record) as its previous one.
    void offerWeekly(RecordType type, double total) {
      final best = current[type];
      final sameWeek = best != null && weekStart(best.achievedOn) == week;
      offer(type, total, previous: sameWeek ? () => best.previousValue : null);
    }

    if (weekStart(workout.date) != week) {
      week = weekStart(workout.date);
      weekKm = 0;
      weekVolume = 0;
    }
    if (workout.date != lastDay) {
      streak = lastDay != null && workout.date == addDays(lastDay, 1)
          ? streak + 1
          : 1;
      lastDay = workout.date;
    }

    final lifts = <StrengthLift, WorkoutSet>{};
    ({double value, String setId, bool isEstimate})? mile;
    ({double value, String setId, bool isEstimate})? fiveK;
    WorkoutSet? longest;
    final strongest = <StrengthLift, ({double kg, WorkoutSet set})>{};

    ({double value, String setId, bool isEstimate})? faster(
      ({double value, String setId, bool isEstimate})? best,
      WorkoutSet set,
      double targetKm,
    ) {
      final km = set.distanceKm!;
      final seconds = set.durationSeconds ?? 0;
      // 3.1 miles is a 5K, although it is 11 m short.
      if (km < targetKm * distanceTolerance || seconds <= 0) return best;
      final value = seconds * targetKm / km;
      if (best != null && value >= best.value) return best;
      return (value: value, setId: set.id, isEstimate: km > targetKm * 1.01);
    }

    for (final exercise in workout.exercises) {
      final lift = exerciseById(exercise.exerciseId)?.lift;
      for (final set in exercise.sets) {
        if (lift != null && (set.reps ?? 0) >= 1) {
          final kg = set.weightKg ?? 0;
          if (kg > (lifts[lift]?.weightKg ?? 0)) lifts[lift] = set;
          final max = estimateOneRepMax(kg, set.reps!);
          if (max > (strongest[lift]?.kg ?? 0)) {
            strongest[lift] = (kg: max, set: set);
          }
        }
        final km = set.distanceKm ?? 0;
        if (exercise.exerciseId == 'running' && km > 0 && km.isFinite) {
          weekKm += km;
          if (km > (longest?.distanceKm ?? 0)) longest = set;
          mile = faster(mile, set, mileKm);
          fiveK = faster(fiveK, set, 5);
        }
      }
    }
    weekVolume += calculateWorkoutVolume(
      workout,
      fallbackBodyweightKg: fallbackBodyweightKg,
    );

    for (final (lift, type) in const [
      (StrengthLift.bench, RecordType.benchPress),
      (StrengthLift.squat, RecordType.squat),
      (StrengthLift.deadlift, RecordType.deadlift),
    ]) {
      final set = lifts[lift];
      if (set != null) offer(type, set.weightKg!, setId: set.id);
    }
    for (final (lift, type) in const [
      (StrengthLift.bench, RecordType.benchE1rm),
      (StrengthLift.squat, RecordType.squatE1rm),
      (StrengthLift.deadlift, RecordType.deadliftE1rm),
    ]) {
      final best = strongest[lift];
      if (best != null) {
        offer(
          type,
          best.kg,
          setId: best.set.id,
          isEstimate: best.set.reps! > 1,
        );
      }
    }
    final bench = current[RecordType.benchE1rm];
    final squat = current[RecordType.squatE1rm];
    final deadlift = current[RecordType.deadliftE1rm];
    if (bench != null && squat != null && deadlift != null) {
      offer(
        RecordType.powerliftingTotal,
        bench.value + squat.value + deadlift.value,
        isEstimate: bench.isEstimate || squat.isEstimate || deadlift.isEstimate,
      );
    }
    for (final (type, run) in [
      (RecordType.fastestMile, mile),
      (RecordType.fastest5k, fiveK),
    ]) {
      if (run != null) {
        offer(type, run.value, setId: run.setId, isEstimate: run.isEstimate);
      }
    }
    if (longest != null) {
      offer(RecordType.longestRun, longest.distanceKm!, setId: longest.id);
    }
    offerWeekly(RecordType.mostWeeklyDistance, weekKm);
    offerWeekly(RecordType.mostWeeklyVolume, weekVolume);
    if (streak >= 2) offer(RecordType.longestStreak, streak.toDouble());
  }
  return events;
}

/// The standing record of each type in [events] from [replayRecords].
Map<RecordType, PersonalRecord> currentRecords(
  Iterable<PersonalRecord> events,
) => {for (final e in events) e.type: e};
