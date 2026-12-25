import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/data/coach_controller.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/pro_membership.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/coach.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/ai_coach/ai_coach_screen.dart';
import 'package:horsepower/features/log/planned_workout.dart';
import 'package:horsepower/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/test_database.dart';
import '../../prefs.dart';
import '../screen_harness.dart';

/// A workout covering all six areas, saved at [createdAt].
Workout _full({String id = 'full', DateTime? createdAt}) => Workout(
  id: id,
  name: 'Full',
  date: testToday,
  createdAt: createdAt ?? testToday,
  exercises: [
    for (final e in ['bench_press', 'deadlift'])
      WorkoutExercise(
        id: '$id-$e',
        exerciseId: e,
        sets: [WorkoutSet(id: '$id-$e-1', weightKg: 80, reps: 5)],
      ),
  ],
);

/// Saved settings with a plan made on [createdOn] after a full workout.
Map<String, Object> _saved({
  DateTime? createdOn,
  CoachAnswers answers = const CoachAnswers(days: 3),
}) {
  final day = createdOn ?? testToday;
  final plan = makePlan(
    profile: sampleProfile,
    answers: answers,
    level: sampleProfile.trainingExperience,
    workouts: [_full()],
    today: day,
    now: day.add(const Duration(hours: 1)),
  )!;
  final state = CoachState(answers: answers, consent: true, plan: plan);
  return {'coach': jsonEncode(state.toJson())};
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

bool _enabled(WidgetTester tester, String key) =>
    tester
        .widget<FilledButton>(
          find.descendant(
            of: find.byKey(Key(key)),
            matching: find.byType(FilledButton),
          ),
        )
        .onPressed !=
    null;

void main() {
  testWidgets('is locked until one workout covers five areas', (tester) async {
    await pumpScreen(
      tester,
      const AiCoachScreen(),
      workouts: [liftWorkout('bench_press', 60)],
    );
    expect(textWith('Best single workout: 3 of 5'), findsOneWidget);
    expect(find.byKey(const Key('coachArea-legs')), findsOneWidget);
    expect(find.byKey(const Key('coachMake')), findsNothing);
    expect(textWith('Test version: fixed rules'), findsOneWidget);
    await _tap(tester, 'coachLog');
    expect(find.text('AT /log'), findsOneWidget);
  });

  testWidgets('needs days, injuries and consent, then keeps the plan', (
    tester,
  ) async {
    final app = await pumpScreen(
      tester,
      const AiCoachScreen(),
      workouts: [_full()],
    );
    expect(_enabled(tester, 'coachMake'), isFalse);
    await _tap(tester, 'coachDays3');
    await _tap(tester, 'coachNoInjury');
    expect(_enabled(tester, 'coachMake'), isFalse, reason: 'no consent');
    await _tap(tester, 'coachConsent');
    expect(_enabled(tester, 'coachMake'), isTrue);
    await _tap(tester, 'coachMake');

    expect(textWith('Starting estimate'), findsOneWidget);
    expect(find.byKey(const Key('coachDay2')), findsOneWidget);
    expect(find.byKey(const Key('coachDay3')), findsNothing);
    expect(textWith('fixed rules in the app, not from AI'), findsOneWidget);
    expect(textWith('3 more workouts'), findsOneWidget);

    // Away and back, and again as after a restart.
    app.router.go('/log');
    await tester.pumpAndSettle();
    app.router.go('/');
    await tester.pumpAndSettle();
    expect(textWith('Starting estimate'), findsOneWidget);
    final container = _container(tester);
    final restarted = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          container.read(sharedPreferencesProvider),
        ),
      ],
    );
    addTearDown(restarted.dispose);
    expect(restarted.read(coachProvider), container.read(coachProvider));
    expect(restarted.read(coachProvider).plan, isNotNull);
  });

  testWidgets('hands a day to the Log tab', (tester) async {
    await pumpScreen(
      tester,
      const AiCoachScreen(),
      workouts: [_full()],
      prefs: _saved(),
    );
    final container = _container(tester);
    final day = container.read(coachProvider).plan!.days.first;
    await _tap(tester, 'coachStartDay0');
    expect(find.text('AT /log'), findsOneWidget);
    final planned = container.read(plannedWorkoutProvider)!;
    expect(planned.name, 'Full body');
    expect(planned.date, testToday);
    expect(
      [for (final e in planned.exercises) e.exerciseId],
      [for (final e in day.exercises) e.exerciseId],
    );
    expect(planned.exercises.first.sets.length, day.exercises.first.sets);
    expect(planned.exercises.first.sets.first.weightKg, day.exercises.first.kg);
  });

  testWidgets('adjusts after three more workouts', (tester) async {
    final app = await pumpScreen(
      tester,
      const AiCoachScreen(),
      workouts: [_full()],
      prefs: _saved(),
    );
    final repository = WorkoutRepository(app.db);
    final later = testToday.add(const Duration(days: 1));
    await repository.save(_full(id: 'a', createdAt: later));
    await repository.save(_full(id: 'b', createdAt: later));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('coachAdjust')), findsNothing);
    expect(textWith('Log 1 more workout'), findsOneWidget);
    await repository.save(_full(id: 'c', createdAt: later));
    await tester.pumpAndSettle();
    final container = _container(tester);
    final before = container.read(coachProvider).plan!;
    await _tap(tester, 'coachAdjust');
    final after = container.read(coachProvider).plan!;
    expect(after.adjusted, isTrue);
    expect(after.createdOn, before.createdOn);
    expect(after.createdAt, before.createdAt);
    expect(textWith('Adjusted to your workouts'), findsOneWidget);
    expect(find.byKey(const Key('coachAdjust')), findsNothing);
  });

  testWidgets('limits new plans, except for changed injuries', (tester) async {
    await pumpScreen(
      tester,
      const AiCoachScreen(),
      workouts: [_full()],
      prefs: _saved(createdOn: DateTime.utc(2026, 12, 2)),
    );
    await _tap(tester, 'coachChange');
    expect(textWith('A new plan works from 2026-12-09'), findsOneWidget);
    expect(_enabled(tester, 'coachMake'), isFalse);
    await _tap(tester, 'coachInjury-knee');
    expect(textWith('A new plan works from'), findsNothing);
    expect(_enabled(tester, 'coachMake'), isTrue);
    await _tap(tester, 'coachMake');
    final plan = _container(tester).read(coachProvider).plan!;
    expect(plan.answers.injuries, {BodyPart.knee});
    expect(plan.createdOn, testToday);
  });

  testWidgets('lets Pro make a new plan the next day', (tester) async {
    await pumpScreen(
      tester,
      const AiCoachScreen(),
      workouts: [_full()],
      prefs: _saved(createdOn: DateTime.utc(2026, 12, 2)),
      overrides: [isProProvider.overrideWithValue(true)],
    );
    await _tap(tester, 'coachChange');
    expect(_enabled(tester, 'coachMake'), isTrue);
  });

  testWidgets('says when no safe plan can be built', (tester) async {
    await pumpScreen(
      tester,
      const AiCoachScreen(),
      workouts: [_full()],
      prefs: _saved(),
    );
    await _tap(tester, 'coachChange');
    for (final part in BodyPart.values) {
      await _tap(tester, 'coachInjury-${part.name}');
    }
    await _tap(tester, 'coachMake');
    expect(textWith('cannot build a safe plan'), findsOneWidget);
    // The old plan was not made for these injuries.
    expect(_container(tester).read(coachProvider).plan, isNull);
    expect(find.byKey(const Key('coachMake')), findsOneWidget);
  });

  testWidgets('deletes the plan and answers, but not the wait', (tester) async {
    await pumpScreen(
      tester,
      const AiCoachScreen(),
      workouts: [_full()],
      prefs: _saved(),
    );
    final last = _container(tester).read(coachProvider).lastPlanOn;
    expect(last, isNotNull);
    await _tap(tester, 'coachDelete');
    expect(textWith('and not before'), findsOneWidget);
    await _tap(tester, 'coachDeleteConfirm');
    expect(
      _container(tester).read(coachProvider),
      CoachState(lastPlanOn: last),
    );
    await _tap(tester, 'coachDays3');
    await _tap(tester, 'coachNoInjury');
    await _tap(tester, 'coachConsent');
    expect(_enabled(tester, 'coachMake'), isFalse);
    expect(textWith('You can make a new plan from'), findsOneWidget);
  });

  testWidgets('a new plan varies; one for changed injuries keeps the wait', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const AiCoachScreen(),
      workouts: [_full()],
      prefs: _saved(createdOn: DateTime.utc(2026, 12, 2)),
      overrides: [isProProvider.overrideWithValue(true)],
    );
    final container = _container(tester);
    final old = container.read(coachProvider).plan!;
    await _tap(tester, 'coachChange');
    await _tap(tester, 'coachMake');
    final next = container.read(coachProvider);
    expect(next.plan!.variant, old.variant + 1);
    expect(next.plan!.days, isNot(old.days));
    expect(next.lastPlanOn, next.plan!.createdOn);

    // Switching an injury on and off brings the same plan back.
    await _tap(tester, 'coachChange');
    await _tap(tester, 'coachInjury-knee');
    await _tap(tester, 'coachMake');
    expect(container.read(coachProvider).lastPlanOn, next.lastPlanOn);
    await _tap(tester, 'coachChange');
    await _tap(tester, 'coachNoInjury');
    await _tap(tester, 'coachMake');
    expect(container.read(coachProvider).plan!.days, next.plan!.days);
  });

  testWidgets('injuries that leave no plan can be corrected', (tester) async {
    await pumpScreen(
      tester,
      const AiCoachScreen(),
      workouts: [_full()],
      prefs: _saved(),
    );
    final container = _container(tester);
    await _tap(tester, 'coachChange');
    for (final p in BodyPart.values) {
      await _tap(tester, 'coachInjury-${p.name}');
    }
    await _tap(tester, 'coachMake');
    expect(container.read(coachProvider).plan, isNull);
    await _tap(tester, 'coachNoInjury');
    await _tap(tester, 'coachInjury-ankle');
    expect(_enabled(tester, 'coachMake'), isTrue);
    await _tap(tester, 'coachMake');
    expect(container.read(coachProvider).plan, isNotNull);
  });

  for (final (made, kept) in [
    (DateTime.utc(2026, 12, 3), true),
    (DateTime.utc(2026, 11, 27), true),
    (DateTime.utc(2026, 11, 26), false),
  ]) {
    testWidgets('resetting all data keeps only a running wait: $made', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const SettingsScreen(),
        prefs: _saved(createdOn: made),
      );
      final container = _container(tester);
      expect(container.read(coachProvider).plan, isNotNull);
      await tester.scrollUntilVisible(find.text('Reset all data'), 200);
      await tester.tap(find.text('Reset all data'));
      await tester.pumpAndSettle();
      expect(
        textWith('the date of your last coach plan'),
        kept ? findsOneWidget : findsNothing,
      );
      await _tap(tester, 'settingsResetConfirm');
      expect(
        container.read(coachProvider),
        kept ? CoachState(lastPlanOn: made) : const CoachState(),
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('coach'), kept ? isNotNull : isNull);
    });
  }

  test('starts empty from what it cannot read', () async {
    final unknown = (_saved()['coach']! as String).replaceAll(
      '"squat"',
      '"gone"',
    );
    for (final json in ['{', '[]', '{"answers":{"days":"x"}}', unknown]) {
      final container = ProviderContainer(
        overrides: [
          await prefsOverride({'coach': json}),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(coachProvider), const CoachState(), reason: json);
    }
  });

  for (final (lang, scale, width) in layouts) {
    for (final (state, workouts, prefs) in [
      ('locked', <Workout>[], <String, Object>{}),
      ('questions', [_full()], <String, Object>{}),
      ('plan', [_full()], _saved(answers: const CoachAnswers(days: 5))),
    ]) {
      testWidgets('$state fits, $lang $scale $width', (tester) async {
        await pumpScreen(
          tester,
          const AiCoachScreen(),
          lang: lang,
          scale: scale,
          width: width,
          workouts: workouts,
          prefs: prefs,
        );
        expect(tester.takeException(), isNull);
        if (state == 'plan') await _tap(tester, 'coachChange');
        await scrollThrough(tester);
      });
    }
  }

  testWidgets('with a plan there is no second suggestion to start', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const AiCoachScreen(),
      workouts: [_full()],
      prefs: _saved(),
    );
    expect(find.byKey(const Key('coachStartDay0')), findsOneWidget);
    expect(find.byKey(const Key('coachStart')), findsNothing);
  });

  testWidgets('what hurts also counts for the suggestion', (tester) async {
    await pumpScreen(
      tester,
      const AiCoachScreen(),
      workouts: [_full()],
      prefs: _saved(
        answers: const CoachAnswers(days: 3, injuries: {BodyPart.knee}),
      ),
    );
    final ids = _container(tester).read(suggestionProvider).exerciseIds;
    expect(ids.where(ruledOutExercises({BodyPart.knee}).contains), isEmpty);
  });
}
