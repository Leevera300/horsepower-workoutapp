import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/personal_record.dart';
import 'package:horsepower/domain/records.dart';
import 'package:horsepower/domain/workout.dart';

import 'helpers.dart';

List<PersonalRecord> replay(List<Workout> history) =>
    replayRecords(history, fallbackBodyweightKg: 80, fallbackAge: 30);

PersonalRecord? best(List<Workout> history, RecordType type) =>
    currentRecords(replay(history))[type];

Workout runs(String id, DateTime date, double km, int seconds) =>
    workout(id, date, [
      ex('running', [run(km, seconds)]),
    ]);

Workout bench(String id, DateTime date, double kg, [int reps = 5]) =>
    workout(id, date, [
      ex('bench_press', [lift(kg, reps)]),
    ]);

void main() {
  test('200 m jog sets no pace record', () {
    final types = replay([runs('a', day(12, 1), 0.2, 40)]).map((r) => r.type);
    expect(types, isNot(contains(RecordType.fastestMile)));
    expect(types, isNot(contains(RecordType.fastest5k)));
  });

  test('10 km run yields mile and 5K estimates', () {
    final history = [runs('a', day(12, 1), 10, 3000)];
    final fiveK = best(history, RecordType.fastest5k)!;
    expect(fiveK.value, 1500);
    expect(fiveK.isEstimate, isTrue);
    expect(
      best(history, RecordType.fastestMile)!.value,
      closeTo(482.8032, 1e-6),
    );
    expect(best(history, RecordType.longestRun)!.value, 10);
  });

  test('within 1% of the distance is not an estimate', () {
    PersonalRecord fiveK(double km) =>
        best([runs('a', day(12, 1), km, 1500)], RecordType.fastest5k)!;
    expect(fiveK(5).isEstimate, isFalse);
    expect(fiveK(5.05).isEstimate, isFalse);
    expect(fiveK(5.06).isEstimate, isTrue);
    // 3.1 miles.
    expect(fiveK(4.989).isEstimate, isFalse);
    expect(
      best([runs('a', day(12, 1), 4.97, 1500)], RecordType.fastest5k),
      isNull,
    );
  });

  test('lower time beats; cycling sets no run record', () {
    final history = [
      runs('a', day(12, 1), 5, 1500),
      runs('b', day(12, 2), 5, 1600),
      runs('c', day(12, 3), 5, 1400),
      workout('d', day(12, 4), [
        ex('cycling', [run(40, 3600)]),
      ]),
    ];
    final events = replay(history)
        .where((r) => r.type == RecordType.fastest5k)
        .toList();
    expect(events.map((r) => r.workoutId), ['a', 'c']);
    expect(events.first.previousValue, isNull);
    expect(events.last.previousValue, 1500);
    expect(best(history, RecordType.longestRun)!.value, 5);
  });

  test('lifts need a rep; total needs all three', () {
    expect(replay([bench('a', day(12, 1), 100, 0)]), isEmpty);
    final history = [
      bench('a', day(12, 1), 100),
      workout('b', day(12, 3), [
        ex('squat', [lift(140)]),
      ]),
    ];
    expect(best(history, RecordType.powerliftingTotal), isNull);
    history.add(
      workout('c', day(12, 5), [
        ex('deadlift', [lift(180), lift(170)]),
        ex('incline_db_press', [lift(500)]),
      ]),
    );
    final total = best(history, RecordType.powerliftingTotal)!;
    expect(total.value, closeTo(490, 1e-9)); // 5 reps are worth 7/6
    expect(total.isEstimate, isTrue);
    expect(total.id, 'powerliftingTotal:c');
    expect(best(history, RecordType.benchPress)!.value, 100);
    final deadlift = best(history, RecordType.deadlift)!;
    expect(deadlift.setId, history.last.exercises.first.sets.first.id);
  });

  test('editing a workout down or deleting it removes its PR', () {
    final a = bench('a', day(12, 1), 100);
    final b = bench('b', day(12, 2), 110);
    expect(best([a, b], RecordType.benchPress)!.id, 'benchPress:b');
    final edited = bench('b', day(12, 2), 90);
    expect(best([a, edited], RecordType.benchPress)!.id, 'benchPress:a');
    expect(best([a], RecordType.benchPress)!.value, 100);
  });

  test('order is date, createdAt, id', () {
    final history = [
      bench('b', day(12, 1), 100),
      bench('a', day(12, 1), 90),
      bench('z', day(11, 30), 80),
    ];
    expect(
      replay(history)
          .where((r) => r.type == RecordType.benchPress)
          .map((r) => r.workoutId),
      ['z', 'a', 'b'],
    );
  });

  test('weekly totals keep the best from before the week', () {
    final history = [
      runs('a', day(12, 1), 3, 900), // Tuesday
      runs('b', day(12, 6), 2, 600), // Sunday, same week
      runs('c', day(12, 7), 4, 1200), // Monday
      runs('d', day(12, 8), 3, 900),
      runs('e', day(12, 9), 1, 300),
    ];
    final events = replay(history)
        .where((r) => r.type == RecordType.mostWeeklyDistance)
        .toList();
    expect(
      [for (final r in events) (r.workoutId, r.value, r.previousValue)],
      [('a', 3, null), ('b', 5, null), ('d', 7, 5), ('e', 8, 5)],
    );
  });

  test('weekly volume', () {
    final history = [
      bench('a', day(12, 6), 100),
      bench('b', day(12, 7), 60),
      bench('c', day(12, 8), 60),
    ];
    final record = best(history, RecordType.mostWeeklyVolume)!;
    expect((record.value, record.previousValue), (600, 500));
  });

  test('longest streak starts at 2 days', () {
    final history = [
      for (final d in [1, 2, 3, 10, 11, 12, 13]) bench('$d', day(12, d), 50),
    ];
    final events = replay(history)
        .where((r) => r.type == RecordType.longestStreak);
    expect(
      [for (final r in events) (r.workoutId, r.value, r.previousValue)],
      [('2', 2, null), ('3', 3, 2), ('13', 4, 3)],
    );
  });

  test('weight class and age group come from the workout or the fallback', () {
    final saved = bench(
      'a',
      day(12, 1),
      100,
    ).copyWith(bodyweightKg: 95, age: 41);
    final record = best([saved], RecordType.benchPress)!;
    expect(record.bodyweightKg, 95);
    expect(record.weightClass, WeightClass.from90to100);
    expect(record.ageGroup, AgeGroup.from40to44);
    final old = best([bench('b', day(12, 1), 100)], RecordType.benchPress)!;
    expect(old.bodyweightKg, 80);
    expect(old.ageGroup, AgeGroup.from30to34);
    expect(old.achievedOn, day(12, 1));
  });
}
