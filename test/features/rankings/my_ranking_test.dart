import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/features/rankings/rankings_screen.dart';

import '../screen_harness.dart';

void main() {
  testWidgets('ranks the profile with its standing records', (tester) async {
    await pumpScreen(
      tester,
      const RankingsScreen(),
      workouts: [liftWorkout('bench_press', 121)],
    );
    expect(find.text('121 kg'), findsWidgets);
    expect(textWith('Weight: 90 – 100 kg'), findsOneWidget);
    expect(textWith('Age: 30 – 34'), findsOneWidget);
  });

  testWidgets('a new user has no record yet', (tester) async {
    await pumpScreen(tester, const RankingsScreen());
    expect(find.text('No record yet'), findsOneWidget);
  });
}
