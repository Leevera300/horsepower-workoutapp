import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/data/workout_csv.dart';

import '../domain/helpers.dart';

void main() {
  test('one row per set, oldest first, with awkward text quoted', () {
    final csv = workoutsCsv([
      workout('Run', day(12, 2), [
        ex('running', [run(5, 1500)]),
      ]),
      workout('Push, "heavy"', day(12, 1), [
        ex('bench_press', [lift(80), lift(82.5, 3)]),
      ]).copyWith(notes: 'two\nlines'),
    ], (id) => id);
    expect(
      csv,
      [
        'date,workout,exercise,set,weight_kg,reps,distance_km,seconds,notes',
        '2026-12-01,"Push, ""heavy""",bench_press,1,80.0,5,,,"two\nlines"',
        '2026-12-01,"Push, ""heavy""",bench_press,2,82.5,3,,,"two\nlines"',
        '2026-12-02,Run,running,1,,,5.0,1500,',
      ].join('\r\n'),
    );
  });
}
