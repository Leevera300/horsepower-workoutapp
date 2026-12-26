import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/snapshot_repository.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/user_stats.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../data/test_database.dart';
import '../prefs.dart';

/// Thursday 3 December 2026.
final testToday = DateTime.utc(2026, 12, 3);

/// One lift on [daysAgo], 3 sets of [kg] x 5.
Workout liftWorkout(String exerciseId, double kg, {int daysAgo = 0}) {
  final date = DateTime.utc(2026, 12, 3 - daysAgo);
  final id = '$exerciseId-$daysAgo';
  return Workout(
    id: id,
    name: 'Day $daysAgo',
    date: date,
    createdAt: date,
    exercises: [
      WorkoutExercise(
        id: 'e-$id',
        exerciseId: exerciseId,
        sets: [
          for (var i = 0; i < 3; i++)
            WorkoutSet(id: 's$i-$id', weightKg: kg, reps: 5),
        ],
      ),
    ],
  );
}

/// [screen] at '/', with stub routes, over an in-memory database.
Future<({GoRouter router, AppDatabase db})> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  String lang = 'en',
  double scale = 1,
  double width = 390,
  DateTime? now,
  List<Workout> workouts = const [],
  List<UserStats> snapshots = const [],
  List<Override> overrides = const [],
  Map<String, Object> prefs = const {},
}) async {
  tester.view.physicalSize = Size(width * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final db = memoryDatabase();
  addTearDown(db.close);
  await ProfileRepository(
    db,
    () => now ?? DateTime(2026, 12, 3, 12),
  ).save(sampleProfile);
  for (final w in workouts) {
    await WorkoutRepository(db).save(w);
  }
  for (final s in snapshots) {
    await SnapshotRepository(db).add(s);
  }
  Widget stub(GoRouterState s) => Scaffold(body: Text('AT ${s.uri}'));
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(body: screen),
      ),
      for (final path in [
        '/log',
        '/workout/:id',
        '/stat/:key',
        '/records',
        '/muscle-map',
        '/ai-coach',
        '/settings',
      ])
        GoRoute(path: path, builder: (_, s) => stub(s)),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        await prefsOverride(prefs),
        databaseProvider.overrideWithValue(db),
        initialProfileProvider.overrideWithValue(sampleProfile),
        clockProvider.overrideWithValue(() => now ?? DateTime(2026, 12, 3, 12)),
        ...overrides,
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
  return (router: router, db: db);
}

/// Text containing [s], also when keepAll joined its words.
Finder textWith(String s) => find.byWidgetPredicate(
  (w) =>
      w is RichText &&
      w.text.toPlainText().replaceAll('\u2060', '').contains(s),
);

/// Scrolls the whole page through; any overflow fails the test.
Future<void> scrollThrough(WidgetTester tester) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -6000));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

/// The sizes every screen must fit.
const layouts = [
  ('en', 1.0, 390.0),
  ('en', 1.3, 390.0),
  ('en', 1.3, 360.0),
  ('ko', 1.0, 390.0),
  ('ko', 1.3, 360.0),
];
