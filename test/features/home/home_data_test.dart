import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/home/home_screen.dart';
import 'package:horsepower/shared/character_stage.dart';
import 'package:material_ui/material_ui.dart';

import '../screen_harness.dart';

Future<void> _open(WidgetTester tester, String title) async {
  final f = find.text(title);
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  for (final (lang, scale, width) in layouts) {
    testWidgets('new user fits $lang x$scale w$width', (tester) async {
      await pumpScreen(
        tester,
        const HomeScreen(),
        lang: lang,
        scale: scale,
        width: width,
      );
      expect(tester.takeException(), isNull);
      expect(
        textWith(lang == 'en' ? 'No workouts yet' : '아직 운동 기록이'),
        findsOneWidget,
      );
      await scrollThrough(tester);
    });
  }

  testWidgets('new user: zeros and a button to the Log tab', (tester) async {
    await pumpScreen(tester, const HomeScreen());
    expect(textWith('0/7'), findsOneWidget);
    expect(find.text('Leg Day'), findsOneWidget);
    expect(find.text('Trained (0)'), findsOneWidget);
    // Nothing is missed before there is anything to miss.
    expect(find.text('Not trained yet'), findsOneWidget);
    expect(find.textContaining('Missed'), findsNothing);
    expect(find.byKey(const Key('homeWelcome')), findsOneWidget);
    final button = find.byKey(const Key('homeLogWorkout'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('AT /log'), findsOneWidget);
  });

  testWidgets('shows the saved workouts and follows changes', (tester) async {
    final app = await pumpScreen(
      tester,
      const HomeScreen(),
      workouts: [liftWorkout('bench_press', 100, daysAgo: 1)],
    );
    expect(find.byKey(const Key('homeWelcome')), findsNothing);
    expect(textWith('1/7'), findsOneWidget);
    expect(find.text('Day 1'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('1,500 kg'), findsOneWidget);
    expect(find.text('Trained (3)'), findsOneWidget);
    expect(find.text('Lower Body Day'), findsOneWidget);

    await WorkoutRepository(app.db).save(liftWorkout('squat', 120));
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('1,800 kg'), findsOneWidget);
    await _open(tester, 'Recent workout');
    expect(find.text('AT /workout/squat-0'), findsOneWidget);
  });

  testWidgets('an older workout shows its date', (tester) async {
    await pumpScreen(
      tester,
      const HomeScreen(),
      workouts: [liftWorkout('squat', 100, daysAgo: 9)],
    );
    expect(find.text('Nov 24'), findsOneWidget);
    expect(textWith('0/7'), findsOneWidget);
  });

  testWidgets('a date in another year shows it', (tester) async {
    await pumpScreen(
      tester,
      const HomeScreen(),
      workouts: [liftWorkout('squat', 100, daysAgo: 360)],
    );
    expect(find.text('Dec 8, 2025'), findsOneWidget);
  });

  testWidgets('a workout dated tomorrow, after flying west, counts', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const HomeScreen(),
      workouts: [liftWorkout('squat', 100, daysAgo: -1)],
    );
    expect(find.text('Day -1'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(textWith('1/7'), findsOneWidget);
  });

  testWidgets('after flying west into last week, both weeks count', (
    tester,
  ) async {
    // The device is on Sunday the 6th; the bench press is from Monday the 7th.
    final monday = liftWorkout('bench_press', 100, daysAgo: -4);
    final sunday = liftWorkout(
      'squat',
      100,
      daysAgo: -3,
    ).copyWith(createdAt: DateTime.utc(2026, 12, 7, 5));
    await pumpScreen(
      tester,
      const HomeScreen(),
      workouts: [monday, sunday],
      now: DateTime(2026, 12, 6, 20),
    );
    expect(find.text('Day -3'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(textWith('1/7'), findsOneWidget);
    // The three of the bench press and those of the squat.
    final trained = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    ).read(trainedThisWeekProvider);
    expect(trained, containsAll([MuscleGroup.chest, MuscleGroup.quads]));
  });

  testWidgets('a long name without spaces stays readable', (tester) async {
    await pumpScreen(
      tester,
      const HomeScreen(),
      lang: 'ko',
      workouts: [liftWorkout('squat', 100).copyWith(name: '가슴어깨삼두집중루틴')],
    );
    final text = find.byWidgetPredicate(
      (x) => x is Text && x.data?.replaceAll('\u2060', '') == '가슴어깨삼두집중루틴',
    );
    final box = tester.renderObject<RenderBox>(text);
    expect(tester.getRect(text).height, box.size.height);
  });

  testWidgets('a word in the workout name stays whole', (tester) async {
    final w = liftWorkout('squat', 100).copyWith(name: 'Workout');
    await pumpScreen(
      tester,
      const HomeScreen(),
      lang: 'ko',
      width: 360,
      workouts: [w],
    );
    final name = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byWidgetPredicate(
          (x) => x is Text && x.data?.replaceAll('\u2060', '') == 'Workout',
        ),
        matching: find.byType(RichText),
      ),
    );
    final text = name.text.toPlainText();
    expect(
      name
          .getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: text.length),
          )
          .map((b) => b.top)
          .toSet(),
      hasLength(1),
    );
  });

  testWidgets('the whole character shows on a tablet', (tester) async {
    await pumpScreen(tester, const HomeScreen(), width: 820);
    final stage = tester.getRect(find.byKey(const Key('homeStage')));
    final figure = tester.getRect(find.byType(CharacterFigure));
    expect(figure.top, greaterThanOrEqualTo(stage.top));
    expect(figure.height, greaterThan(250));
  });
}
