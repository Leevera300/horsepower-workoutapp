import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/exercise_progress.dart';
import 'package:horsepower/domain/workout.dart';

import 'helpers.dart';

WorkoutSet reps(int n) => WorkoutSet(id: 'r$n', reps: n);

void main() {
  test('one point per workout by date, stars only for a new best', () {
    final history = [
      workout('c', day(12, 5), [
        ex('squat', [lift(75), lift(80, 3), lift(80, 4)]),
      ]),
      workout('a', day(12, 1), [
        ex('squat', [lift(70)]),
      ]),
      workout('b', day(12, 3), [
        ex('squat', [lift(65)]),
        ex('bench_press', [lift(90)]),
      ]),
      workout('d', day(12, 7), [
        ex('squat', [lift(80)]),
      ]),
      workout('e', day(12, 8), [
        ex('bench_press', [lift(90)]),
      ]),
    ];
    final points = exerciseProgress(history, 'squat', ProgressMetric.heaviest);
    expect([for (final p in points) p.workoutId], ['a', 'b', 'c', 'd']);
    expect([for (final p in points) p.value], [70, 65, 80, 80]);
    expect([for (final p in points) p.isBest], [false, false, true, false]);
    expect(points[2].reps, 4);
    expect(
      exerciseProgress(history, 'squat', ProgressMetric.volume)[2].value,
      75 * 5 + 80 * 3 + 80 * 4,
    );
    expect(progressMetrics(history, 'squat'), [
      ProgressMetric.heaviest,
      ProgressMetric.volume,
    ]);
    expect(trainedExercises(history), ['bench_press', 'squat']);
  });

  test('light weights show their steps', () {
    final history = [
      for (final (i, kg) in [20.0, 22.5].indexed)
        workout('$i', day(12, i + 1), [
          ex('squat', [lift(kg, 10)]),
        ]).copyWith(bodyweightKg: 80),
    ];
    final points = exerciseProgress(history, 'squat', ProgressMetric.volume);
    expect([for (final p in points) p.value], [200, 225]);
    expect(points.last.isBest, isTrue);
  });

  test('bodyweight exercises count repetitions, planks time', () {
    final history = [
      workout('a', day(12, 1), [
        ex('pull_up', [reps(5), reps(4)]),
        ex('plank', const [WorkoutSet(id: 'p', durationSeconds: 45)]),
      ]),
    ];
    expect(progressMetrics(history, 'pull_up'), [
      ProgressMetric.mostReps,
      ProgressMetric.totalReps,
    ]);
    expect(
      exerciseProgress(
        history,
        'pull_up',
        ProgressMetric.totalReps,
      ).single.value,
      9,
    );
    expect(progressMetrics(history, 'plank'), [ProgressMetric.time]);
  });

  test('a faster pace is the better one', () {
    final history = [
      for (final (i, s) in [1500, 1600, 1450].indexed)
        workout('$i', day(12, i + 1), [
          ex('running', [run(5, s)]),
        ]),
    ];
    expect(progressMetrics(history, 'running'), [
      ProgressMetric.distance,
      ProgressMetric.pace,
    ]);
    final points = exerciseProgress(history, 'running', ProgressMetric.pace);
    expect([for (final p in points) p.value], [300, 320, 290]);
    expect([for (final p in points) p.isBest], [false, false, true]);
  });

  test('without numbers there is nothing to show', () {
    final history = [
      workout('a', day(12, 1), [
        ex('running', [run(0)]),
      ]),
    ];
    expect(progressMetrics(history, 'running'), isEmpty);
    expect(progressMetrics(history, 'squat'), isEmpty);
  });

  test('one ride with a distance leaves the times of the others', () {
    Workout ride(int d, {double? km}) => workout('$d', day(12, d), [
      ex('cycling', [
        WorkoutSet(id: 's$d', distanceKm: km, durationSeconds: 1800),
      ]),
    ]);
    expect(
      progressMetrics([ride(1), ride(2), ride(3, km: 12)], 'cycling'),
      contains(ProgressMetric.time),
    );
    expect(
      progressMetrics([ride(3, km: 12)], 'cycling'),
      isNot(contains(ProgressMetric.time)),
    );
  });
}
