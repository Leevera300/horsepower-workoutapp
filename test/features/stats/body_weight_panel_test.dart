import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/data/body_weight_repository.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/features/stats/body_weight_panel.dart';
import 'package:material_ui/material_ui.dart';

import '../screen_harness.dart';

const _panel = SingleChildScrollView(child: BodyWeightPanel());

String _text(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key))).data!.replaceAll('\u2060', '');

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('starts at the profile weight and logs a change', (tester) async {
    final (:db, router: _) = await pumpScreen(
      tester,
      _panel,
      workouts: [
        liftWorkout('squat', 60, daysAgo: 2),
        liftWorkout('squat', 60),
      ],
    );
    expect(find.byType(LineChart), findsOneWidget);
    expect(_text(tester, 'progressLatest'), '92 kg');
    expect(textWith('Log your weight again'), findsOneWidget);
    expect(find.byKey(const Key('bodyWeightDelete')), findsNothing);

    // A wrong number is refused.
    await _tap(tester, 'bodyWeightLog');
    // The old weight is selected, before and after a tap: typing replaces it.
    TextSelection selection() => tester
        .state<EditableTextState>(find.byType(EditableText))
        .textEditingValue
        .selection;
    const all = TextSelection(baseOffset: 0, extentOffset: 2);
    expect(selection(), all);
    await _tap(tester, 'bodyWeightField');
    expect(selection(), all);
    await tester.enterText(find.byKey(const Key('bodyWeightField')), '9');
    await _tap(tester, 'bodyWeightSave');
    expect(find.text('Enter a number from 30 to 300'), findsOneWidget);

    // On an earlier day, with a decimal comma.
    await tester.enterText(find.byKey(const Key('bodyWeightField')), '94,5');
    await _tap(tester, 'bodyWeightDate');
    await tester.tap(find.text('1'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await _tap(tester, 'bodyWeightSave');
    expect(_text(tester, 'progressLatest'), '92 kg');
    expect(_text(tester, 'progressChange'), '−2.5 kg since your first entry');
    expect(_text(tester, 'bodyWeightWorkouts'), '2 workouts in that time');
    expect((await ProfileRepository(db).load())!.weightKg, 92);

    // Deleting the picked entry, and taking it back.
    await _tap(tester, 'progressPrevious');
    expect(_text(tester, 'progressPicked'), '94.5 kg');
    await _tap(tester, 'bodyWeightDelete');
    expect(textWith('Log your weight again'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(_text(tester, 'progressChange'), '−2.5 kg since your first entry');
  });

  testWidgets('a picked day shows the weight it already has', (tester) async {
    final (:db, router: _) = await pumpScreen(
      tester,
      _panel,
      workouts: [liftWorkout('squat', 60)],
    );
    final weights = BodyWeightRepository(db);
    await weights.save(DateTime.utc(2026, 12), 94.5);
    await weights.save(DateTime.utc(2026, 12, 2), 93);
    await weights.delete(testToday);
    await tester.pumpAndSettle();
    // Today's workout is later than the last weight on the chart.
    expect(find.byKey(const Key('bodyWeightWorkouts')), findsNothing);

    String field() => tester
        .widget<TextField>(find.byKey(const Key('bodyWeightField')))
        .controller!
        .text;
    Future<void> pick(String day) async {
      await _tap(tester, 'bodyWeightDate');
      await tester.tap(find.text(day));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    await _tap(tester, 'bodyWeightLog');
    expect(field(), '93');
    await pick('1');
    expect(field(), '94.5');
    await pick('3');
    expect(field(), '93');
    // What was typed stays.
    await tester.enterText(find.byKey(const Key('bodyWeightField')), '91');
    await pick('1');
    expect(field(), '91');
  });

  for (final (lang, scale, width) in [...layouts, ('ko', 2.0, 320.0)]) {
    testWidgets('fits $lang ×$scale at $width', (tester) async {
      final (:db, router: _) = await pumpScreen(
        tester,
        _panel,
        lang: lang,
        scale: scale,
        width: width,
      );
      await BodyWeightRepository(db).save(DateTime.utc(2026, 11, 20), 94.5);
      await tester.pumpAndSettle();
      await _tap(tester, 'bodyWeightLog');
      expect(tester.takeException(), isNull);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await scrollThrough(tester);
    });
  }
}
