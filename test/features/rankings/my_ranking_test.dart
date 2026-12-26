import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/features/rankings/rankings_screen.dart';

import '../screen_harness.dart';

void main() {
  testWidgets('ranks the profile with its standing records', (tester) async {
    await pumpScreen(
      tester,
      const RankingsScreen(),
      workouts: [
        liftWorkout('bench_press', 90),
        liftWorkout('squat', 120, daysAgo: 1),
        liftWorkout('deadlift', 150, daysAgo: 2),
      ],
    );
    // 5 reps are worth 7/6 of the weight: 105 + 140 + 175.
    expect(find.text('420 kg'), findsWidgets);
    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    expect(find.text('105 kg'), findsWidgets);
    expect(textWith('Weight: 90 – 100 kg'), findsOneWidget);
    expect(textWith('Age: 30 – 34'), findsOneWidget);
  });

  testWidgets('says which lift the total lacks, and opens my summary', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const RankingsScreen(),
      workouts: [liftWorkout('bench_press', 90)],
    );
    expect(find.text('Missing: Squat, Deadlift'), findsOneWidget);
    await tester.tap(find.byKey(const Key('rankingsMine')));
    await tester.pumpAndSettle();
    final person = find.byKey(const Key('rankingsPerson'));
    expect(
      find.descendant(of: person, matching: find.text('105 kg')),
      findsOneWidget,
    );
  });

  testWidgets('a new user has no record yet', (tester) async {
    await pumpScreen(tester, const RankingsScreen());
    expect(find.text('Needs all 3 lifts'), findsOneWidget);
    await tester.tap(find.text('Bench Press'));
    await tester.pumpAndSettle();
    expect(find.text('No record yet'), findsOneWidget);
  });
}
