import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/user_stats.dart';
import 'package:horsepower/features/home/home_data.dart';
import 'package:horsepower/features/stats/radar_chart.dart';
import 'package:horsepower/features/stats/stats_screen.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/test_database.dart';
import '../../prefs.dart';
import '../home/home_fixture.dart';
import '../screen_harness.dart' show liftWorkout;

Future<GoRouter> _pump(
  WidgetTester tester, {
  String lang = 'en',
  double scale = 1,
  double width = 390,
  List<Override> overrides = const [],
  bool empty = false,
}) async {
  final db = memoryDatabase();
  addTearDown(db.close);
  if (!empty) {
    for (final w in [
      liftWorkout('bench_press', 120),
      liftWorkout('squat', 160, daysAgo: 1),
      liftWorkout('deadlift', 190, daysAgo: 2),
    ]) {
      await WorkoutRepository(db).save(w);
    }
  }
  tester.view.physicalSize = Size(width * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: StatsScreen()),
      ),
      GoRoute(
        path: '/stat/:key',
        builder: (_, s) => Text('STAT ${s.pathParameters['key']}'),
      ),
      GoRoute(path: '/records', builder: (_, _) => const Text('RECORDS')),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        await prefsOverride(),
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 3, 12)),
        // The mockup's scores, unless a test brings its own.
        if (!empty) ...(overrides.isEmpty ? [homeFixture[1]] : overrides),
      ],
      child: MaterialApp.router(
        theme: appTheme,
        locale: Locale(lang),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: c!,
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _show(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
}

/// Words joined by keepAll still match.
Finder _text(String s) => find.byWidgetPredicate(
  (w) =>
      w is RichText &&
      w.text.toPlainText().replaceAll('\u2060', '').contains(s),
);

Override _overall(int overall) => homeDataProvider.overrideWithValue(
  HomeData(
    stats: UserStats(
      id: 't',
      strength: 212,
      cardio: 0,
      endurance: 0,
      consistency: 0,
      volume: 0,
      muscleBalance: 0,
      overall: overall,
      computedAt: DateTime(2026),
    ),
    medals: 0,
    daysDone: const {},
    recentWorkoutName: (en: '', ko: ''),
    recentWorkoutMuscles: const [],
    trained: const [],
    missed: MuscleGroup.values,
  ),
);

void main() {
  test('radar edge grows with uncapped stats', () {
    expect(radarMax(const [0, 86]), 100);
    expect(radarMax(const [100]), 100);
    expect(radarMax(const [101]), 150);
    expect(radarMax(const [150, 40]), 150);
    expect(radarMax(const [212]), 250);
  });

  for (final lang in ['en', 'ko']) {
    for (final scale in [1.0, 1.3]) {
      for (final width in [390.0, 360.0]) {
        testWidgets('no overflow $lang x$scale w$width', (tester) async {
          await _pump(tester, lang: lang, scale: scale, width: width);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('English sections', (tester) async {
    await _pump(tester);
    for (final s in [
      'Stats',
      'Overview',
      'Progress',
      'Your Stats',
      'Muscle\nBalance',
      '86 (P)',
      '39 (B)',
      'Divisions',
      'Legend',
      '150+',
      '120 – 149',
      '0 – 19',
      '66 (G)',
      'Next: Platinum (80)',
      '14 points to Platinum',
      'Your PRs (Personal Records)',
      'Bench Press',
      '120 kg',
      '160 kg',
      '190 kg',
    ]) {
      expect(_text(s), findsWidgets, reason: s);
    }
    expect(find.byKey(const Key('statsRadar')), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Legend')).dy,
      lessThan(tester.getTopLeft(find.text('Rookie')).dy),
    );
  });

  testWidgets('Korean sections', (tester) async {
    await _pump(tester, lang: 'ko');
    for (final s in ['스탯', '디비전', '플래티넘까지 14점', '나의 PR (개인 기록)', '전체 보기']) {
      expect(_text(s), findsWidgets, reason: s);
    }
  });

  testWidgets('tabs switch', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(_text('No history yet'), findsOneWidget);
    expect(find.text('Your Stats'), findsNothing);
    await tester.tap(find.byKey(const Key('progressChip_cardio')));
    await tester.pumpAndSettle();
    expect(_text('Progress · Cardio'), findsOneWidget);
    await tester.tap(find.text('PRs'));
    await tester.pumpAndSettle();
    expect(find.text('Powerlifting Total'), findsOneWidget);
    expect(find.text('548.3 kg'), findsOneWidget);
    await tester.tap(find.text('Overview'));
    await tester.pumpAndSettle();
    expect(find.text('Your Stats'), findsOneWidget);
  });

  testWidgets('new user has zeros and no records', (tester) async {
    await _pump(tester, empty: true);
    expect(_text('0 (R)'), findsWidgets);
    expect(find.text('No record yet'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('stat labels and View All navigate', (tester) async {
    final router = await _pump(tester);
    for (final key in [
      'strength',
      'cardio',
      'endurance',
      'consistency',
      'volume',
      'muscleBalance',
    ]) {
      final label = find.byKey(Key('statsStat_$key'));
      await _show(tester, label);
      await tester.tap(label);
      await tester.pumpAndSettle();
      expect(find.text('STAT $key'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
    }
    await _show(tester, find.text('View All'));
    await tester.tap(find.text('View All'));
    await tester.pumpAndSettle();
    expect(find.text('RECORDS'), findsOneWidget);
  });

  testWidgets('Legend has no next division', (tester) async {
    await _pump(tester, overrides: [_overall(180)]);
    expect(tester.takeException(), isNull);
    expect(find.text('Top division'), findsOneWidget);
    expect(_text('Next:'), findsNothing);
    expect(_text('212 (L)'), findsOneWidget);
  });
}
