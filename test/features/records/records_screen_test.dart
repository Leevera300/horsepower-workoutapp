import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/records/records_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../screen_harness.dart';

Finder _in(RecordType type, String s) =>
    find.descendant(of: find.byKey(ValueKey(type)), matching: textWith(s));

final Workout _run = Workout(
  id: 'run',
  name: 'Run',
  date: testToday,
  createdAt: testToday,
  exercises: [
    const WorkoutExercise(
      id: 'e-run',
      exerciseId: 'running',
      sets: [WorkoutSet(id: 's-run', distanceKm: 6, durationSeconds: 1800)],
    ),
  ],
);

final List<Workout> _history = [
  liftWorkout('bench_press', 100, daysAgo: 8),
  liftWorkout('bench_press', 110),
  liftWorkout('squat', 140, daysAgo: 2),
  liftWorkout('deadlift', 170, daysAgo: 1),
  _run,
];

void main() {
  for (final (lang, scale, width) in layouts) {
    testWidgets('fits $lang x$scale w$width', (tester) async {
      await pumpScreen(
        tester,
        const RecordsScreen(),
        lang: lang,
        scale: scale,
        width: width,
        workouts: _history,
      );
      expect(tester.takeException(), isNull);
      await scrollThrough(tester);
    });
  }

  testWidgets('new user has no record in any of the ten', (tester) async {
    await pumpScreen(tester, const RecordsScreen());
    for (final type in RecordType.values) {
      expect(_in(type, 'No record yet'), findsOneWidget, reason: type.name);
    }
  });

  testWidgets('values, dates, previous values and estimates', (tester) async {
    await pumpScreen(tester, const RecordsScreen(), workouts: _history);
    expect(_in(RecordType.benchPress, '110 kg'), findsOneWidget);
    expect(_in(RecordType.benchPress, 'Dec 3, 2026'), findsOneWidget);
    expect(_in(RecordType.benchPress, 'Previous: 100 kg'), findsOneWidget);
    // The best one-rep max of each lift, not the latest record.
    expect(_in(RecordType.powerliftingTotal, '490 kg'), findsOneWidget);
    expect(_in(RecordType.fastest5k, '25:00'), findsOneWidget);
    expect(_in(RecordType.fastest5k, 'Estimated'), findsOneWidget);
    expect(_in(RecordType.longestRun, '6 km'), findsOneWidget);
    expect(_in(RecordType.benchPress, 'Estimated'), findsNothing);
  });

  testWidgets('Korean', (tester) async {
    await pumpScreen(tester, const RecordsScreen(), lang: 'ko');
    expect(textWith('아직 기록이 없습니다'), findsWidgets);
  });
}
