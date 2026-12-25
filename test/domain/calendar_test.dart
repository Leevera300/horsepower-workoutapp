import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/domain/calendar.dart';
import 'package:horsepower/domain/workout.dart';

import 'helpers.dart';

List<String> ids(List<Workout> w) => [for (final x in w) x.id];

void main() {
  // 2026-12-06 is a Sunday.
  final history = [
    workout('sun', day(12, 6)),
    workout('mon', day(12, 7)),
    workout('mon2', day(12, 7)),
    workout('nov', day(11, 30)),
    workout('nye', day(12, 31)),
    workout('jan', day(1, 1, 2027)),
  ];

  test('week runs Monday to Sunday', () {
    expect(weekStart(day(12, 6)), day(11, 30));
    expect(weekStart(day(12, 7)), day(12, 7));
    expect(weekKey(day(12, 13)), '2026-12-07');
    expect(weekKey(day(1, 1, 2027)), '2026-12-28');
    expect(ids(workoutsInWeek(history, day(12, 6))), ['sun', 'nov']);
    expect(ids(workoutsInWeek(history, day(12, 9))), ['mon', 'mon2']);
    expect(ids(workoutsInWeek(history, day(12, 31))), ['nye', 'jan']);
    expect(workoutDaysInWeek(history, day(12, 7)), 1);
  });

  test('month boundary', () {
    expect(ids(workoutsInMonth(history, day(11, 1))), ['nov']);
    expect(ids(workoutsInMonth(history, day(12, 1))), [
      'sun',
      'mon',
      'mon2',
      'nye',
    ]);
    expect(ids(workoutsInMonth(history, day(1, 31, 2027))), ['jan']);
  });

  test('rolling 7 and 30 days include both ends', () {
    final list = [
      for (final n in [0, 6, 7, 29, 30, -1])
        workout('$n', addDays(day(12, 31), -n)),
    ];
    expect(ids(lastDays(list, day(12, 31), 7)), ['0', '6']);
    expect(ids(lastDays(list, day(12, 31), 30)), ['0', '6', '7', '29']);
  });

  test('current and longest streak', () {
    final list = [
      for (final d in [1, 2, 3, 4, 8, 9]) workout('$d', day(12, d)),
    ];
    expect(currentStreak(list, day(12, 9)), 2);
    expect(currentStreak(list, day(12, 10)), 2);
    expect(currentStreak(list, day(12, 11)), 0);
    expect(longestStreak(list), 4);
    expect(longestStreak([]), 0);
    expect(currentStreak([], day(12, 9)), 0);
    expect(
      longestStreak([workout('a', day(2, 28)), workout('b', day(3, 1))]),
      2,
    );
  });

  test('after flying west, the day of the last workout still counts', () {
    final today = DateTime.utc(2026, 12, 25);
    Workout on(int day) => Workout(
      id: '$day',
      name: '',
      date: DateTime.utc(2026, 12, day),
      createdAt: today,
      exercises: const [],
    );
    expect(trainingDay([on(24), on(25)], today), today);
    expect(trainingDay([on(26), on(25)], today), DateTime.utc(2026, 12, 26));
    // Only one day can be gained; anything later is a wrong clock.
    expect(trainingDay([on(27)], today), today);
    expect(currentStreak([on(26), on(25)], trainingDay([on(26)], today)), 2);
  });

  test('day arithmetic is unaffected by DST changes', () {
    for (final d in [day(3, 8), day(3, 29), day(10, 25), day(11, 1)]) {
      expect(addDays(d, 1).difference(d), const Duration(days: 1));
      expect(addDays(d, 1).hour, 0);
    }
  });

  test('stored date does not move with the time zone', () {
    // Run with any TZ: the date is a string in storage and UTC in memory.
    final w = workout('a', day(12, 6));
    final json = w.toJson();
    expect(json['date'], '2026-12-06');
    expect(Workout.fromJson(json).date, day(12, 6));
  });

  test('today is the local calendar date of the injected clock', () {
    for (final time in [
      DateTime(2026, 12, 6, 0, 1),
      DateTime(2026, 12, 6, 23, 59),
    ]) {
      final container = ProviderContainer(
        overrides: [clockProvider.overrideWithValue(() => time)],
      );
      addTearDown(container.dispose);
      expect(todayOf(container.read(clockProvider)), day(12, 6));
      expect(todayOf(time.toUtc), day(12, 6));
    }
  });
}
