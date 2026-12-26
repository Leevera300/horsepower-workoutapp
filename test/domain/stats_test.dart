import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/records.dart';
import 'package:horsepower/domain/stats/formulas.dart';
import 'package:horsepower/domain/stats/recalculate.dart';
import 'package:horsepower/domain/stats/spec_functions.dart';
import 'package:horsepower/domain/suggestion.dart';
import 'package:horsepower/domain/user_stats.dart';
import 'package:horsepower/domain/workout.dart';

import 'helpers.dart';

UserStats stats(List<Workout> history, DateTime today) => recalculateStats(
  history,
  replayRecords(history, fallbackBodyweightKg: 80, fallbackAge: 30),
  today,
  'id',
  today,
);

void main() {
  test('division boundaries', () {
    const thresholds = [0, 20, 40, 60, 80, 100, 120, 150];
    for (var i = 0; i < thresholds.length; i++) {
      expect(getDivisionFromStat(thresholds[i]), Division.values[i]);
      if (i > 0) {
        expect(getDivisionFromStat(thresholds[i] - 1), Division.values[i - 1]);
        expect(getNextDivision(thresholds[i] - 1), Division.values[i]);
      }
    }
    expect(getDivisionFromStat(180), Division.legend);
    expect(getNextDivision(180), isNull);
  });

  test('overall weights', () {
    double one({
      double s = 0,
      double c = 0,
      double e = 0,
      double k = 0,
      double v = 0,
      double m = 0,
    }) => calculateOverallStat(
      strength: s,
      cardio: c,
      endurance: e,
      consistency: k,
      volume: v,
      muscleBalance: m,
    );
    expect(one(s: 100), closeTo(30, 1e-9));
    expect(one(c: 100), closeTo(20, 1e-9));
    expect(one(e: 100), closeTo(15, 1e-9));
    expect(one(k: 100), closeTo(15, 1e-9));
    expect(one(v: 100), closeTo(10, 1e-9));
    expect(one(m: 100), closeTo(10, 1e-9));
    expect(one(s: double.nan, c: -5), 0);
  });

  test('strength', () {
    expect(
      calculateStrengthStat(
        benchKg: 120,
        squatKg: 160,
        deadliftKg: 190,
      ).round(),
      89,
    );
    expect(calculateStrengthStat(), 0);
    expect(calculateStrengthStat(benchKg: double.nan, squatKg: -10), 0);
    expect(calculateStrengthStat(benchKg: 1000), greaterThan(150));
  });

  test('pace and cardio', () {
    expect(calculateRunningPace(5, 1500), 5);
    expect(calculateRunningPace(0, 1500), 0);
    expect(calculateRunningPace(null, null), 0);
    expect(calculateCardioStat(), 0);
    expect(
      calculateCardioStat(milePace: 6, fiveKPace: 6, bestPace: 6),
      closeTo(60, 1e-9),
    );
    expect(calculateCardioStat(milePace: 4), closeTo(31.5, 1e-9));
    expect(calculateCardioStat(fiveKPace: 4), closeTo(31.5, 1e-9));
    expect(calculateCardioStat(bestPace: 4), closeTo(27, 1e-9));
    expect(calculateCardioStat(bestPace: 1), greaterThan(100));
  });

  test('endurance, consistency, volume', () {
    expect(
      calculateEnduranceStat(
        weeklyKm: 10,
        longestRunKm: 10,
        totalCardioHours: 10,
      ),
      closeTo(42, 1e-9),
    );
    expect(calculateEnduranceStat(weeklyKm: -1, longestRunKm: double.nan), 0);
    expect(calculateEnduranceStat(longestRunKm: 100), 250);
    expect(
      calculateConsistencyStat(
        daysLast7: 7,
        currentStreak: 10,
        workoutsLast30: 20,
      ),
      96,
    );
    expect(calculateConsistencyStat(currentStreak: 400), 400);
    expect(
      calculateVolumeStat(
        weeklyKg: 4000,
        totalKg: 100000,
        totalSets: 200,
        totalReps: 2000,
      ),
      closeTo(15, 1e-9),
    );
    expect(calculateVolumeStat(weeklyKg: -1), 0);
    final w = workout('a', day(12, 1), [
      ex('bench_press', [lift(100), lift(-5), lift(double.nan)]),
      ex('running', [run(5, 1500)]),
    ]);
    expect(calculateWorkoutVolume(w), 500);
  });

  test('muscle balance rewards evenness', () {
    final all = {for (final m in MuscleGroup.values) m: 3.0};
    expect(calculateMuscleBalanceStat(all), closeTo(106, 1e-9));
    expect(
      calculateMuscleBalanceStat({
        MuscleGroup.chest: 20,
        MuscleGroup.biceps: 20,
        MuscleGroup.triceps: 20,
      }),
      closeTo(100 * 3 / 11, 1e-9),
    );
    expect(calculateMuscleBalanceStat({}), 0);
    expect(calculateMuscleBalanceStat({MuscleGroup.chest: double.nan}), 0);
  });

  test('recalculateStats windows and weighting', () {
    final history = [
      workout('old', day(10, 1), [
        ex('bench_press', [lift(120)]),
        ex('squat', [lift(160)]),
        ex('deadlift', [lift(190)]),
      ]),
      workout('new', day(12, 1), [
        ex('running', [run(10, 3600)]),
        ex('cycling', [run(30, 3600)]),
      ]),
    ];
    final s = stats(history, day(12, 2));
    // Estimated from 5 reps: 120, 160 and 190 kg times 7/6.
    expect(s.strength, 104);
    // Mile, 5K and best pace are all 6 min/km.
    expect(s.cardio, 60);
    // The ride is worth 9 km of running: 1.5*19 + 2.5*10 + 0.2*2
    expect(s.endurance, 54);
    // 8*1 day + streak 1 + 1.5*1
    expect(s.consistency, 11);
    // 0 this week, 2350 kg, 3 sets, 15 reps
    expect(s.volume, 0);
    // Run and ride: cardio 2, quads, hamstrings, calves 1 each.
    expect(s.muscleBalance, (100 * 25 / 7 / 11).round());
    expect(stats([], day(12, 2)).overall, 0);
  });

  test('a run under 1 km sets no average pace; future workouts ignored', () {
    final history = [
      workout('jog', day(12, 1), [
        ex('running', [run(0.2, 30)]),
      ]),
      workout('future', day(12, 20), [
        ex('running', [run(10, 3000)]),
      ]),
    ];
    final s = recalculateStats(history, [], day(12, 2), 'id', day(12, 2));
    expect(s.cardio, 0);
  });

  test('same history scores the same on Sunday and Monday', () {
    final history = [
      workout('a', day(12, 4), [
        ex('bench_press', [lift(80)]),
      ]),
      workout('b', day(12, 6), [
        ex('running', [run(5, 1500)]),
      ]),
    ];
    final sunday = stats(history, day(12, 6));
    final monday = stats(history, day(12, 7));
    expect(monday.copyWith(computedAt: sunday.computedAt), sunday);
  });

  test('more reps at the same weight raise strength, up to 12', () {
    int strength(int reps) => stats([
      workout('a', day(12, 1), [
        ex('bench_press', [lift(120, reps)]),
      ]),
    ], day(12, 1)).strength;
    expect(strength(1), 28);
    expect(strength(8), greaterThan(strength(5)));
    expect(strength(30), strength(12));
  });

  test('bodyweight exercises count for volume and strength', () {
    Workout of(String id, WorkoutSet set) => workout('a', day(12, 1), [
      ex(id, [set]),
    ]).copyWith(bodyweightKg: 80);
    const reps = WorkoutSet(id: 's', reps: 10);
    expect(calculateWorkoutVolume(of('push_up', reps)), closeTo(512, 1e-6));
    expect(calculateWorkoutVolume(of('squat', reps)), closeTo(560, 1e-6));
    // An added weight counts instead; without a share nothing does.
    expect(calculateWorkoutVolume(of('squat', lift(100, 10))), 1000);
    expect(calculateWorkoutVolume(of('bench_press', reps)), 0);
    expect(
      calculateWorkoutVolume(
        workout('a', day(12, 1), [
          ex('pull_up', [reps]),
        ]),
        fallbackBodyweightKg: 70,
      ),
      700,
    );
    final s = stats([of('push_up', reps)], day(12, 1));
    // 80 * 0.64 * (1 + 10/30) * 0.28 / 1.2
    expect(s.strength, 16);
    // It is no lift, so there is no record.
    expect(
      replayRecords(
        [of('squat', reps)],
        fallbackBodyweightKg: 80,
        fallbackAge: 30,
      ).map((r) => r.type),
      isNot(contains(RecordType.squat)),
    );
  });

  test('cardio other than running counts for part of a run', () {
    for (final (id, set) in [
      ('cycling', run(20, 3600)),
      ('walking', run(4, 2400)),
      ('jump_rope', const WorkoutSet(id: 's', durationSeconds: 1200)),
    ]) {
      final history = [
        workout('a', day(12, 1), [
          ex(id, [set]),
        ]),
      ];
      final s = stats(history, day(12, 1));
      expect(s.cardio, greaterThan(0), reason: id);
      expect(s.endurance, greaterThan(0), reason: id);
      expect(
        replayRecords(
          history,
          fallbackBodyweightKg: 80,
          fallbackAge: 30,
        ).map((r) => r.type),
        isNot(contains(RecordType.longestRun)),
      );
    }
  });

  test('a light weight never counts for less than none', () {
    Workout squat(double? kg) => workout('a', day(12, 1), [
      ex('squat', [WorkoutSet(id: 's', weightKg: kg, reps: 5)]),
    ]).copyWith(bodyweightKg: 80);
    expect(
      calculateWorkoutVolume(squat(5)),
      calculateWorkoutVolume(squat(null)),
    );
  });

  test('spec-named wrappers', () {
    final w = workout('a', day(12, 1), [
      ex('bench_press', [lift(80)]),
    ]);
    expect(detectMusclesWorked(w.exercises), hasLength(3));
    final records = detectPersonalRecords(
      w,
      [],
      fallbackBodyweightKg: 80,
      fallbackAge: 30,
    );
    expect(records.map((r) => r.type), contains(RecordType.benchPress));
    expect(calculateMedalsEarned(w, records), 40);
    expect(getSuggestedWorkoutFocus({}).focus, WorkoutFocus.leg);
  });

  test('added weight never lowers strength', () {
    int strength(double? kg) => stats([
      workout('a', day(12, 1), [
        ex('lunge', [WorkoutSet(id: 's', weightKg: kg, reps: 5)]),
      ]).copyWith(bodyweightKg: 80),
    ], day(12, 2)).strength;
    expect(strength(null), greaterThan(0));
    expect(strength(5), strength(null));
    expect(strength(100), greaterThan(strength(null)));
  });
}
