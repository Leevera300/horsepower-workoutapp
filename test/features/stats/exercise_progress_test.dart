import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/exercise_progress.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/stats/exercise_progress_list.dart';
import 'package:horsepower/features/stats/exercise_progress_screen.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
import 'package:material_ui/material_ui.dart';

import '../screen_harness.dart';

final List<Workout> _squats = [
  liftWorkout('squat', 60, daysAgo: 2),
  liftWorkout('squat', 70, daysAgo: 1),
  liftWorkout('squat', 65),
];

String _text(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key))).data!.replaceAll('\u2060', '');

void main() {
  testWidgets('shows the latest value, the change and the picked workout', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const ExerciseProgressScreen('squat'),
      workouts: _squats,
    );
    expect(find.text('Squat progress'), findsOneWidget);
    expect(_text(tester, 'progressLatest'), '65 kg');
    expect(_text(tester, 'progressChange'), '+5 kg since the first workout');
    expect(_text(tester, 'progressPicked'), '65 kg × 5');
    expect(find.text('New best'), findsNothing);

    await tester.tap(find.byKey(const Key('progressPrevious')));
    await tester.pumpAndSettle();
    expect(_text(tester, 'progressPicked'), '70 kg × 5');
    expect(find.text('New best'), findsOneWidget);

    // Tapping the first point.
    final chart = tester.getRect(find.byKey(const Key('exerciseChart')));
    await tester.tapAt(Offset(chart.left + 52, chart.center.dy));
    await tester.pumpAndSettle();
    expect(_text(tester, 'progressPicked'), '60 kg × 5');
    expect(find.text('First workout'), findsOneWidget);

    await tester.tap(find.text('Total weight'));
    await tester.pumpAndSettle();
    expect(_text(tester, 'progressLatest'), '975 kg');
  });

  testWidgets('one workout, and none', (tester) async {
    await pumpScreen(
      tester,
      const ExerciseProgressScreen('squat'),
      workouts: [_squats.first],
    );
    expect(textWith('One more workout'), findsOneWidget);
    await pumpScreen(tester, const ExerciseProgressScreen('deadlift'));
    expect(find.byType(LineChart), findsNothing);
    expect(textWith('No workout with this exercise yet'), findsOneWidget);
  });

  testWidgets('the list shows what was trained', (tester) async {
    await pumpScreen(
      tester,
      const SingleChildScrollView(child: ExerciseProgressList()),
      workouts: _squats,
    );
    expect(find.byKey(const Key('exerciseRow_squat')), findsOneWidget);
    expect(find.text('65 kg'), findsOneWidget);
    expect(find.byKey(const Key('exerciseRow_deadlift')), findsNothing);
  });

  for (final (lang, scale, width) in [...layouts, ('ko', 2.0, 320.0)]) {
    testWidgets('fits $lang ×$scale at $width', (tester) async {
      await pumpScreen(
        tester,
        const ExerciseProgressScreen('squat'),
        workouts: _squats,
        lang: lang,
        scale: scale,
        width: width,
      );
      expect(find.byType(SegmentedTabs<ProgressMetric>), findsOneWidget);
      await scrollThrough(tester);
    });
  }

  test('the axis has round steps and leaves room above', () {
    for (final (ys, metric) in [
      ([60.0, 70.0, 65.0], ProgressMetric.heaviest),
      ([80.0], ProgressMetric.heaviest),
      ([5.0, 5.0], ProgressMetric.mostReps),
      ([1.0], ProgressMetric.mostReps),
      ([3.1, 10.0], ProgressMetric.distance),
      ([-300.0, -290.0], ProgressMetric.pace),
      ([12000.0, 45000.0], ProgressMetric.volume),
      ([30.0, 20000.0], ProgressMetric.time),
    ]) {
      final r = axisRange(ys, metric);
      final lines = (r.high - r.low) / r.step;
      expect(lines, closeTo(lines.roundToDouble(), 1e-6), reason: '$ys');
      expect(lines, inInclusiveRange(2, 6), reason: '$ys');
      for (final y in ys) {
        expect(y, inInclusiveRange(r.low, r.high));
      }
    }
  });
}
