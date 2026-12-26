import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/app.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/preferences.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/app/router.dart';
import 'package:horsepower/data/body_weight_repository.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/log/form_fields.dart';
import 'package:horsepower/features/log/planned_workout.dart';
import 'package:horsepower/shared/units.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/test_database.dart';

final _now = DateTime(2026, 12, 22, 12);

late ProviderContainer _container;
late AppDatabase _db;

GoRouter get _router => _container.read(routerProvider);

Future<void> _pump(
  WidgetTester tester, {
  String lang = 'en',
  double scale = 1,
  double width = 390,
  AppDatabase? database,
}) async {
  tester.view.physicalSize = Size(width * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues({'locale': lang});
  final prefs = await SharedPreferences.getInstance();
  _db = database ?? memoryDatabase();
  if (database == null) addTearDown(_db.close);
  await ProfileRepository(_db).save(sampleProfile);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(_db),
        initialProfileProvider.overrideWithValue(sampleProfile),
        clockProvider.overrideWithValue(() => _now),
      ],
      child: const HorsePowerApp(),
    ),
  );
  await tester.pumpAndSettle();
  _container = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
  // The derived providers only run while something listens.
  _container
    ..listen(statsProvider, (_, _) {})
    ..listen(standingRecordsProvider, (_, _) {})
    ..listen(medalBalanceProvider, (_, _) {});
  _router.go('/log');
  await tester.pumpAndSettle();
}

Finder _key(String k) => find.byKey(Key(k));

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Leaves the summary by its last button, which is built once in view.
Future<void> _done(WidgetTester tester) async {
  await tester.drag(_key('summary'), const Offset(0, -3000));
  await tester.pumpAndSettle();
  await _tap(tester, find.text('Done'));
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  await tester.enterText(_key(key), text);
  await tester.pumpAndSettle();
}

Future<void> _add(
  WidgetTester tester,
  String id,
  String search, {
  String button = 'Add exercise',
}) async {
  await _tap(tester, find.text(button));
  await _type(tester, 'exerciseSearch', search);
  await _tap(tester, _key('pick_$id'));
}

/// Types the sets of exercise [e], adding rows as needed.
Future<void> _sets(
  WidgetTester tester,
  int e,
  List<(String kg, String reps)> sets,
) async {
  for (final (i, (kg, reps)) in sets.indexed) {
    if (i > 0) await _tap(tester, find.text('Add Set').at(e));
    await _type(tester, 'weight_${e}_$i', kg);
    await _type(tester, 'reps_${e}_$i', reps);
  }
}

Future<void> _save(WidgetTester tester, [String label = 'Save Workout']) =>
    _tap(tester, find.text(label));

Future<List<Workout>> _stored() => WorkoutRepository(_db).load();

Future<void> _pushDay(WidgetTester tester) async {
  await _add(tester, 'bench_press', 'bench');
  await _sets(tester, 0, [('80', '10'), ('85', '8'), ('90', '5')]);
  await _add(tester, 'incline_db_press', 'incline');
  await _sets(tester, 1, [('30', '10'), ('32,5', '8')]);
  await _add(tester, 'triceps_pushdown', 'pushdown');
  await _sets(tester, 2, [('25', '12'), ('27.5', '10')]);
}

String _field(WidgetTester tester, String key) =>
    tester.widget<TextField>(_key(key)).controller!.text;

/// The app closed and opened again, with the same settings and database.
Future<void> _restart(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
        databaseProvider.overrideWithValue(_db),
        initialProfileProvider.overrideWithValue(sampleProfile),
        clockProvider.overrideWithValue(() => _now),
      ],
      child: const HorsePowerApp(),
    ),
  );
  await tester.pumpAndSettle();
  _container = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
  _router.go('/log');
  await tester.pumpAndSettle();
}

String _text(WidgetTester tester, String key) =>
    tester.widget<Text>(_key(key)).data!;

void main() {
  testWidgets('a tapped box is empty, and keeps its number if left', (
    tester,
  ) async {
    await _pump(tester);
    await _add(tester, 'bench_press', 'bench');
    await _sets(tester, 0, [('80', '10'), ('80', '10')]);
    String shown(String key) =>
        tester.widget<TextField>(_key(key)).controller!.text;

    await _tap(tester, _key('reps_0_1'));
    expect(shown('reps_0_1'), '');
    // Still counted, and copied by a new set.
    expect(find.text('1,600 kg'), findsOneWidget);
    await _tap(tester, find.text('Add Set'));
    expect(shown('reps_0_1'), '10');
    expect(shown('reps_0_2'), '10');

    await _tap(tester, _key('weight_0_1'));
    await _tap(tester, _key('reps_0_1'));
    expect(shown('weight_0_1'), '80');
    tester.testTextInput.enterText('8');
    await tester.pumpAndSettle();
    await _tap(tester, _key('weight_0_2'));
    expect(shown('reps_0_1'), '8');

    // Saving with a box still open keeps its number.
    await _save(tester);
    final sets = (await _stored()).single.exercises.single.sets;
    expect(sets.map((s) => s.reps), [10, 8, 10]);
    expect(sets.map((s) => s.weightKg), [80, 80, 80]);
  });

  testWidgets('each exercise shows its target muscles', (tester) async {
    await _pump(tester);
    await _add(tester, 'bench_press', 'bench');
    expect(
      find.text('Target: Chest · Also: Triceps, Shoulders'),
      findsOneWidget,
    );
  });

  testWidgets('saving scrolls to the first mistake', (tester) async {
    await _pump(tester);
    await _add(tester, 'bench_press', 'bench');
    await _type(tester, 'reps_0_0', '8');
    await _add(tester, 'incline_db_press', 'incline');
    await _sets(tester, 1, [('30', '10'), ('32.5', '8')]);
    await _add(tester, 'triceps_pushdown', 'pushdown');
    await _sets(tester, 2, [('25', '12'), ('27.5', '10')]);
    await tester.ensureVisible(find.text('Save Workout'));
    await tester.pumpAndSettle();
    expect(_key('weight_0_0').hitTestable(), findsNothing);
    await _save(tester);
    expect(await _stored(), isEmpty);
    expect(find.byType(FormError).hitTestable(), findsOneWidget);
    expect(_key('weight_0_0').hitTestable(), findsOneWidget);
  });

  testWidgets('a new form is empty', (tester) async {
    await _pump(tester);
    expect(find.text('Add an exercise to see muscles'), findsOneWidget);
    expect(find.text('2026-12-22 (Tue)'), findsOneWidget);
    expect(_key('weight_0_0'), findsNothing);
    expect(_key('tabDot'), findsNothing);
    await _save(tester);
    expect(find.textContaining('Nothing to save yet'), findsOneWidget);
    expect(await _stored(), isEmpty);
  });

  testWidgets('Push Day entered exactly, then summarised', (tester) async {
    await _pump(tester);
    await _pushDay(tester);
    for (final m in ['Chest', 'Triceps', 'Shoulders']) {
      expect(find.text(m), findsOneWidget, reason: m);
    }
    await _save(tester);

    final w = (await _stored()).single;
    expect(w.name, 'Push Day');
    expect(w.date, DateTime.utc(2026, 12, 22));
    expect(w.bodyweightKg, 92);
    expect(w.age, 30);
    expect(
      [
        for (final e in w.exercises)
          (e.exerciseId, [for (final s in e.sets) (s.weightKg, s.reps)]),
      ].toString(),
      [
        ('bench_press', [(80.0, 10), (85.0, 8), (90.0, 5)]),
        ('incline_db_press', [(30.0, 10), (32.5, 8)]),
        ('triceps_pushdown', [(25.0, 12), (27.5, 10)]),
      ].toString(),
    );

    // Summary: a PR and a stat delta on a fresh profile.
    expect(_key('summary'), findsOneWidget);
    final scroll = find.descendant(
      of: _key('summary'),
      matching: find.byType(Scrollable),
    );
    Future<void> see(String text) async {
      final found = find.textContaining(text);
      // `first` throws while nothing below is built yet.
      for (var i = 0; i < 20 && found.evaluate().isEmpty; i++) {
        await tester.drag(scroll, const Offset(0, -150));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(found.first);
      await tester.pumpAndSettle();
    }

    await see('3+ exercises bonus');
    await see('Personal record bonus');
    await see('— → 90 kg');
    await see('0 → 25 (+25)'); // strength: 85 * (1 + 8 / 30) * 0.28 / 1.2
    expect(find.text('New division: Bronze'), findsWidgets);
    await see('Done');
    expect(_container.read(medalBalanceProvider), 50);
    expect(_container.read(statsProvider).strength, 25);
    expect(
      _container.read(standingRecordsProvider)[RecordType.benchPress]?.value,
      90,
    );
    expect(await _db.select(_db.statSnapshots).get(), hasLength(1));

    // Done goes Home; the form is empty again.
    await _done(tester);
    expect(_key('home'), findsOneWidget);
    _router.go('/log');
    await tester.pumpAndSettle();
    expect(_key('weight_0_0'), findsNothing);
  });

  testWidgets('volume is live: 80 kg x 10 x 3', (tester) async {
    await _pump(tester);
    await _add(tester, 'bench_press', 'bench');
    await _sets(tester, 0, [('80', '10')]);
    await _tap(tester, find.text('Add Set'));
    await _tap(tester, find.text('Add Set'));
    expect(_text(tester, 'logVolume'), '2,400 kg');
    // An unticked set does not count and is not saved.
    await _tap(tester, _key('done_0_2'));
    expect(_text(tester, 'logVolume'), '1,600 kg');
    await _tap(tester, _key('removeSet_0_2'));
    expect(_key('weight_0_2'), findsNothing);
  });

  testWidgets('Easy Run shows 6:00 /km and counts', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Running'));
    await _type(tester, 'runDistance', '5');
    await _type(tester, 'runM', '30');
    expect(_text(tester, 'logPace'), '6:00 /km');
    expect(_key('tabDot'), findsOneWidget);
    await _save(tester);
    final w = (await _stored()).single;
    expect(w.name, 'Cardio Day');
    expect(w.exercises.single.sets.single.durationSeconds, 1800);
    expect(_container.read(statsProvider).endurance, greaterThan(0));
    expect(_container.read(statsProvider).cardio, greaterThan(0));
    final records = _container.read(standingRecordsProvider);
    expect(records[RecordType.longestRun]?.value, 5);
    expect(records[RecordType.fastest5k]?.value, 1800);
    expect(find.textContaining('6:00 /km'), findsOneWidget);

    // Editing a run opens its tab, filled in.
    _router.go('/workout/${w.id}/edit');
    await tester.pumpAndSettle();
    expect(_text(tester, 'logPace'), '6:00 /km');
  });

  testWidgets('input survives tabs; one save takes both', (tester) async {
    await _pump(tester);
    await _type(tester, 'logName', 'Mixed');
    await _add(tester, 'pull_up', 'pull-up');
    expect(_key('weight_0_0'), findsNothing); // reps only
    await _type(tester, 'reps_0_0', '8');
    await _add(tester, 'plank', 'plank');
    await _type(tester, 'reps_1_0', '60');
    await _tap(tester, find.text('Running'));
    await _type(tester, 'runDistance', '2,5');
    await _type(tester, 'runM', '15');
    expect(_key('tabDot'), findsNWidgets(2));
    _router.go('/dashboard');
    await tester.pumpAndSettle();
    _router.go('/log');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Workout').first);
    expect(find.text('Mixed'), findsOneWidget);
    await _save(tester);
    final w = (await _stored()).single;
    expect(
      [for (final e in w.exercises) e.exerciseId],
      ['pull_up', 'plank', 'running'],
    );
    expect(w.exercises[0].sets.single.reps, 8);
    expect(w.exercises[1].sets.single.durationSeconds, 60);
    expect(w.exercises[2].sets.single.distanceKm, 2.5);
  });

  testWidgets('clear inline errors', (tester) async {
    await _pump(tester);
    await _add(tester, 'bench_press', 'bench');
    await _save(tester);
    expect(find.text('Fill in a set or remove this exercise'), findsOneWidget);
    await _type(tester, 'reps_0_0', '10');
    expect(find.text('Enter a weight from 0 to 600 kg'), findsOneWidget);
    await _type(tester, 'weight_0_0', '80');
    await _type(tester, 'reps_0_0', '2.5');
    expect(find.text('Enter whole reps from 1 to 1000'), findsOneWidget);
    await _type(tester, 'reps_0_0', '10');
    await _tap(tester, find.text('Running'));
    await _type(tester, 'runDistance', '5');
    await _save(tester);
    expect(find.textContaining('Enter a time above 0'), findsOneWidget);
    expect(await _stored(), isEmpty);
  });

  testWidgets('exercise menu reorders and removes', (tester) async {
    await _pump(tester);
    await _add(tester, 'bench_press', 'bench');
    await _add(tester, 'squat', 'squat');
    await _sets(tester, 0, [('80', '5')]);
    await _tap(tester, _key('exerciseMenu_0'));
    await _tap(tester, find.text('Move down'));
    expect(tester.widget<TextField>(_key('weight_1_0')).controller!.text, '80');
    await _tap(tester, _key('exerciseMenu_0'));
    await _tap(tester, find.text('Remove exercise'));
    await _save(tester);
    expect((await _stored()).single.exercises.single.exerciseId, 'bench_press');
  });

  testWidgets('the date cannot be in the future', (tester) async {
    await _pump(tester);
    await _tap(tester, _key('logDate'));
    final picker = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(picker.lastDate, DateTime(2026, 12, 22));
    await _tap(tester, find.text('21'));
    await _tap(tester, find.text('OK'));
    expect(find.text('2026-12-21 (Mon)'), findsOneWidget);
  });

  testWidgets('edit, list, delete; all survive reopen', (tester) async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    var db = memoryDatabase(NativeDatabase(file));
    await _pump(tester, database: db);

    await _add(tester, 'bench_press', 'bench');
    await _sets(tester, 0, [('80', '10')]);
    await _type(tester, 'logName', 'First');
    await _save(tester);
    await _done(tester);
    _router.go('/log');
    await tester.pumpAndSettle();
    final first = (await _stored()).single;
    final balance = _container.read(medalBalanceProvider);

    await _add(tester, 'bench_press', 'bench');
    await _sets(tester, 0, [('100', '3')]);
    await _type(tester, 'logName', 'Heavy');
    await _save(tester);
    await _done(tester);
    _router.go('/log');
    await tester.pumpAndSettle();
    double? bench() =>
        _container.read(standingRecordsProvider)[RecordType.benchPress]?.value;
    expect(bench(), 100);

    // Edit the first one from the list.
    await _tap(tester, find.byTooltip('Calendar'));
    expect(find.text('Week of 2026-12-21 (Mon)'), findsOneWidget);
    await _tap(tester, find.text('First'));
    await _tap(tester, find.text('Edit'));
    expect(find.text('Edit Workout'), findsOneWidget);
    await _type(tester, 'weight_0_0', '82,5');
    // Leaving with changes asks first.
    await _tap(tester, find.byTooltip('Back').last);
    expect(find.text('Discard changes?'), findsOneWidget);
    await _tap(tester, find.text('Keep editing'));
    await _save(tester);
    await _done(tester);
    expect(find.textContaining('82.5 kg × 10'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('825 kg'), findsOneWidget);
    final edited = (await _stored()).firstWhere((w) => w.id == first.id);
    expect(edited.createdAt, first.createdAt);
    expect(edited.exercises.single.id, first.exercises.single.id);

    // Deleting the PR workout restores the earlier record and balance.
    await _tap(tester, find.text('Heavy'));
    await _tap(tester, find.text('Delete'));
    await _tap(tester, _key('confirmDelete'));
    expect(find.text('Heavy'), findsNothing);
    expect(bench(), 82.5);
    expect(_container.read(medalBalanceProvider), balance);
    expect(medalBalance(await LedgerRepository(_db).load()), balance);

    await tester.pumpWidget(const SizedBox());
    await db.close();
    db = memoryDatabase(NativeDatabase(file));
    expect((await WorkoutRepository(db).load()).single.name, 'First');
    await db.close();
  });

  testWidgets('leaving an untouched edit does not ask', (tester) async {
    await _pump(tester);
    await _add(tester, 'bench_press', 'bench');
    await _sets(tester, 0, [('80', '10')]);
    await _save(tester);
    await _done(tester);
    final id = (await _stored()).single.id;
    _router.go('/history');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Push Day'));
    await _tap(tester, find.text('Edit'));
    await _tap(tester, find.byTooltip('Back').last);
    expect(find.text('Discard changes?'), findsNothing);
    expect(
      _router.routerDelegate.currentConfiguration.matches.last.matchedLocation,
      '/workout/$id',
    );
  });

  testWidgets('empty history, then back to the log', (tester) async {
    await _pump(tester);
    await _tap(tester, find.byTooltip('Calendar'));
    expect(find.text('No workouts yet'), findsOneWidget);
    await _tap(tester, find.text('Log workout'));
    expect(_key('log'), findsOneWidget);
    await _tap(tester, find.byTooltip('Back'));
    expect(_key('home'), findsOneWidget);
  });

  for (final (lang, add, addSet, running, save, width, scale) in [
    ('en', 'Add exercise', 'Add Set', 'Running', 'Save Workout', 390.0, 1.0),
    ('en', 'Add exercise', 'Add Set', 'Running', 'Save Workout', 360.0, 1.3),
    ('ko', '운동 추가', '세트 추가', '러닝', '운동 저장', 390.0, 1.3),
    ('ko', '운동 추가', '세트 추가', '러닝', '운동 저장', 360.0, 1.3),
  ]) {
    testWidgets('no overflow $lang at $width x$scale', (tester) async {
      await _pump(tester, lang: lang, width: width, scale: scale);
      expect(tester.takeException(), isNull);
      for (final (id, search) in [
        ('romanian_deadlift', lang == 'en' ? 'romanian' : '루마니안'),
        ('plank', lang == 'en' ? 'plank' : '플랭크'),
        ('cycling', lang == 'en' ? 'cycling' : '사이클'),
      ]) {
        await _add(tester, id, search, button: add);
      }
      await _save(tester, save); // errors showing
      expect(tester.takeException(), isNull);
      await _type(tester, 'weight_0_0', '102.5');
      await _type(tester, 'reps_0_0', '10');
      await _tap(tester, find.text(addSet).first);
      await _type(tester, 'reps_1_0', '60');
      await _type(tester, 'distance_2_0', '12.5');
      await _type(tester, 'time_2_0', '1:05:00');
      await _tap(tester, find.text(running));
      await _type(tester, 'runDistance', '21.1');
      await _type(tester, 'runH', '1');
      await _type(tester, 'runM', '59');
      expect(tester.takeException(), isNull);
      await _save(tester, save);
      expect(tester.takeException(), isNull);
      final summary = find.descendant(
        of: _key('summary'),
        matching: find.byType(Scrollable),
      );
      await tester.drag(summary, const Offset(0, -3000));
      await tester.pumpAndSettle();
      final id = (await _stored()).single.id;
      for (final path in ['/history', '/workout/$id', '/workout/$id/edit']) {
        _router.go(path);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: path);
      }
    });
  }

  testWidgets('Korean labels, default name and reasons', (tester) async {
    await _pump(tester, lang: 'ko');
    expect(find.text('2026-12-22 (화)'), findsOneWidget);
    await _add(tester, 'squat', '스쿼트', button: '운동 추가');
    await _type(tester, 'weight_0_0', '100');
    await _type(tester, 'reps_0_0', '5');
    await _save(tester, '운동 저장');
    expect((await _stored()).single.name, '하체 데이');
    expect(find.text('운동 기록'), findsWidgets);
    expect(find.text('개인 기록 보너스'), findsOneWidget);
  });

  group('coming back to the form', () {
    testWidgets('an unfinished workout survives a restart', (tester) async {
      await _pump(tester);
      await _add(tester, 'bench_press', 'bench');
      await _sets(tester, 0, [('80', '10'), ('85', '8')]);
      await _type(tester, 'logNotes', 'felt good');
      await _tap(tester, _key('done_0_1'));

      await _restart(tester);
      expect(_field(tester, 'weight_0_1'), '85');
      expect(_field(tester, 'logNotes'), 'felt good');
      expect(_key('logUnticked'), findsOneWidget);
      // Leaving a set out is asked about.
      await _save(tester);
      expect(await _stored(), isEmpty);
      await _tap(tester, _key('logConfirm'));
      expect((await _stored()).single.exercises.single.sets, hasLength(1));

      // Saved, so there is nothing left to bring back.
      await _restart(tester);
      expect(_key('weight_0_0'), findsNothing);
    });

    testWidgets('the form can be cleared', (tester) async {
      await _pump(tester);
      expect(_key('logClear'), findsNothing);
      await _add(tester, 'bench_press', 'bench');
      await _tap(tester, _key('logClear'));
      await _tap(tester, _key('logConfirm'));
      expect(_key('weight_0_0'), findsNothing);
      await _restart(tester);
      expect(_key('weight_0_0'), findsNothing);
    });

    testWidgets('last time, and repeating a workout', (tester) async {
      await _pump(tester);
      await _add(tester, 'bench_press', 'bench');
      expect(find.textContaining('Last time'), findsNothing);
      await _sets(tester, 0, [('80', '10'), ('82.5', '8')]);
      await _save(tester);
      await _done(tester);
      final first = (await _stored()).single;
      _router.go('/log');
      await tester.pumpAndSettle();
      await _add(tester, 'bench_press', 'bench');
      expect(find.textContaining('80 kg × 10, 82.5 kg × 8'), findsOneWidget);
      await _tap(tester, _key('useLast_0'));
      expect(_field(tester, 'weight_0_1'), '82.5');

      // Repeating asks before it replaces what is there.
      _router.go('/workout/${first.id}');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Repeat this workout'));
      await _tap(tester, _key('logConfirm'));
      expect(_field(tester, 'logName'), 'Push Day');
      expect(_field(tester, 'reps_0_0'), '10');
      // Nothing is ticked, so nothing is saved by accident.
      await _save(tester);
      expect(await _stored(), hasLength(1));
      expect(find.textContaining('No set is ticked'), findsOneWidget);
      // Typing what was done ticks the set.
      await _type(tester, 'reps_0_0', '9');
      await _save(tester);
      await _tap(tester, _key('logConfirm'));
      final all = await _stored();
      expect(all, hasLength(2));
      final ids = {for (final w in all) w.exercises.single.sets.first.id};
      expect(ids, hasLength(2));
    });

    testWidgets('repeating a workout brings the run, unticked', (tester) async {
      await _pump(tester);
      await _tap(tester, find.text('Running'));
      await _type(tester, 'runDistance', '5.45');
      await _type(tester, 'runM', '31');
      await _type(tester, 'runS', '36');
      expect(_key('runDone'), findsNothing);
      await _save(tester);
      final first = (await _stored()).single;
      _router.go('/workout/${first.id}');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Repeat this workout'));
      expect(_field(tester, 'runDistance'), '5.45');
      expect(_field(tester, 'runM'), '31');

      // Not ticked, so not saved; the tick survives a restart.
      expect(find.textContaining('The run is not ticked'), findsOneWidget);
      expect(find.textContaining('set is not ticked'), findsNothing);
      await _save(tester);
      expect(find.textContaining('The run is not ticked'), findsOneWidget);
      expect(await _stored(), hasLength(1));
      await _restart(tester);
      expect(tester.widget<CheckboxListTile>(_key('runDone')).value, isFalse);
      await _tap(tester, _key('runDone'));
      await _save(tester);
      final all = await _stored();
      expect(all, hasLength(2));
      expect({for (final w in all) w.exercises.single.id}, hasLength(2));
    });

    testWidgets('a cardio time shows how it was read', (tester) async {
      await _pump(tester);
      await _add(tester, 'cycling', 'cycling');
      await _type(tester, 'distance_0_0', '10');
      await _type(tester, 'time_0_0', '2530');
      await tester.tap(_key('distance_0_0'));
      await tester.pumpAndSettle();
      expect(_field(tester, 'time_0_0'), '25:30');
    });

    testWidgets('last time asks before it replaces typed sets', (tester) async {
      await _pump(tester);
      await _add(tester, 'bench_press', 'bench');
      await _sets(tester, 0, [('80', '10')]);
      await _save(tester);
      _router.go('/log');
      await tester.pumpAndSettle();
      await _add(tester, 'bench_press', 'bench');
      await _type(tester, 'weight_0_0', '95');
      await _tap(tester, _key('useLast_0'));
      await _tap(tester, find.text('Keep editing'));
      expect(_field(tester, 'weight_0_0'), '95');
      await _tap(tester, _key('useLast_0'));
      await _tap(tester, _key('logConfirm'));
      expect(_field(tester, 'weight_0_0'), '80');
    });

    testWidgets('a draft left behind by a save is dropped', (tester) async {
      await _pump(tester);
      await _add(tester, 'bench_press', 'bench');
      await _sets(tester, 0, [('80', '10')]);
      final prefs = await SharedPreferences.getInstance();
      final draft = prefs.getString('logDraft')!;
      await _save(tester);
      // As if the app had closed before the draft was gone.
      await prefs.setString('logDraft', draft);
      await _restart(tester);
      expect(_key('weight_0_0'), findsNothing);
      expect(prefs.getString('logDraft'), isNull);
      expect((await _stored()).single.exercises.single.sets, hasLength(1));
    });

    testWidgets('a suggested run opens with its time, unticked', (
      tester,
    ) async {
      await _pump(tester);
      _container
          .read(plannedWorkoutProvider.notifier)
          .plan(
            Workout(
              id: '',
              name: 'Cardio Day',
              date: DateTime.utc(2026, 12, 22),
              createdAt: _now,
              exercises: const [
                WorkoutExercise(
                  id: '',
                  exerciseId: 'running',
                  sets: [WorkoutSet(id: '', durationSeconds: 1200)],
                ),
              ],
            ),
          );
      await tester.pumpAndSettle();
      expect(_field(tester, 'runM'), '20');
      expect(tester.widget<CheckboxListTile>(_key('runDone')).value, isFalse);
      // The distance is asked for once the run is done.
      await _tap(tester, _key('runDone'));
      await _save(tester);
      expect(find.textContaining('Enter a distance'), findsOneWidget);
      await _type(tester, 'runDistance', '3');
      await _save(tester);
      expect((await _stored()).single.exercises.single.exerciseId, 'running');
    });

    testWidgets('the suggestion fills the form', (tester) async {
      await _pump(tester);
      _router.go('/dashboard');
      await tester.pumpAndSettle();
      await _tap(tester, _key('homeStartSuggested'));
      expect(_field(tester, 'logName'), 'Leg Day');
      expect(_field(tester, 'reps_0_0'), '5');
      expect(_key('logUnticked'), findsOneWidget);
    });
  });

  testWidgets('an exercise without weight counts the body', (tester) async {
    await _pump(tester);
    await _add(tester, 'squat', 'squat');
    await _type(tester, 'reps_0_0', '15');
    // 92 kg * 0.7 * 15
    expect(_text(tester, 'logVolume'), '966 kg');
    await _save(tester);
    expect(
      (await _stored()).single.exercises.single.sets.single.weightKg,
      null,
    );
    // A bench press still needs its weight.
    _router.go('/log');
    await tester.pumpAndSettle();
    await _add(tester, 'bench_press', 'bench');
    await _type(tester, 'reps_0_0', '15');
    await _save(tester);
    expect(find.textContaining('Enter a weight'), findsOneWidget);
  });

  testWidgets('search by muscle, and an own exercise', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Add exercise'));
    await _type(tester, 'exerciseSearch', 'calves');
    expect(_key('pick_calf_raise'), findsOneWidget);
    await _type(tester, 'exerciseSearch', '하체');
    expect(_key('pick_squat'), findsOneWidget);
    await _type(tester, 'exerciseSearch', 'rdl');
    expect(_key('pick_romanian_deadlift'), findsOneWidget);
    await _type(tester, 'exerciseSearch', 'Sled Push');
    await _tap(tester, _key('createExercise'));
    await _tap(tester, _key('newMuscle_quads'));
    await _tap(tester, _key('newExerciseSave'));
    expect(find.text('Sled Push'), findsOneWidget);
    await _sets(tester, 0, [('60', '10')]);
    await _save(tester);
    final id = (await _stored()).single.exercises.single.exerciseId;
    expect(id, startsWith('custom_'));

    // Removed from the picker, but the workout keeps its name.
    _router.go('/log');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Add exercise'));
    await _tap(tester, _key('removeOwn_$id'));
    await _tap(tester, _key('removeOwnConfirm'));
    expect(_key('pick_$id'), findsNothing);
    _router.go('/workout/${(await _stored()).single.id}');
    await tester.pumpAndSettle();
    expect(find.text('Sled Push'), findsOneWidget);
    await _db.reset();
    expect(ownExercises, isEmpty);
  });

  testWidgets('pounds and miles', (tester) async {
    await _pump(tester);
    await _add(tester, 'bench_press', 'bench');
    await _sets(tester, 0, [('100', '5')]);
    await _container.read(unitsProvider.notifier).set(Units.imperial);
    await tester.pumpAndSettle();
    expect(_field(tester, 'weight_0_0'), '220.46');
    expect(_text(tester, 'logVolume'), '1,102.3 lb');
    await _type(tester, 'weight_0_0', '225');
    await _tap(tester, find.text('Running').first);
    await _type(tester, 'runDistance', '3');
    await _type(tester, 'runM', '24');
    expect(_text(tester, 'logPace'), '8:00 /mi');
    await _save(tester);
    final w = (await _stored()).single;
    expect(w.exercises.first.sets.single.weightKg, closeTo(102.058, 0.001));
    expect(w.exercises.last.sets.single.distanceKm, closeTo(4.828, 0.001));
    expect(find.textContaining('225 lb'), findsWidgets);
  });

  testWidgets('kilograms with miles, then pounds with kilometres', (
    tester,
  ) async {
    await _pump(tester);
    await _add(tester, 'bench_press', 'bench');
    await _sets(tester, 0, [('100', '5')]);
    await _tap(tester, find.text('Running').first);
    await _type(tester, 'runDistance', '5');
    await _type(tester, 'runM', '25');
    final units = _container.read(unitsProvider.notifier);
    await units.set(const Units(miles: true));
    await tester.pumpAndSettle();
    expect(_field(tester, 'runDistance'), '3.11');
    expect(_text(tester, 'logPace'), '8:03 /mi');
    await units.set(const Units(pounds: true));
    await tester.pumpAndSettle();
    expect(_field(tester, 'runDistance'), '5');
    expect(_text(tester, 'logPace'), '5:00 /km');
    await _save(tester);
    final w = (await _stored()).single;
    expect(w.exercises.first.sets.single.weightKg, 100);
    expect(w.exercises.last.sets.single.distanceKm, 5);
    expect(find.textContaining('220.5 lb'), findsWidgets);
    expect(find.textContaining('5 km'), findsWidgets);
  });

  testWidgets('a restart after switching units keeps the exact weight', (
    tester,
  ) async {
    await _pump(tester);
    await _add(tester, 'bench_press', 'bench');
    await _sets(tester, 0, [('100', '5')]);
    await _tap(tester, find.text('Running').first);
    await _type(tester, 'runDistance', '5');
    await _type(tester, 'runM', '25');
    await _container.read(unitsProvider.notifier).set(Units.imperial);
    await tester.pumpAndSettle();
    await _restart(tester);
    await _save(tester);
    final w = (await _stored()).single;
    expect(w.exercises.first.sets.single.weightKg, 100);
    expect(w.exercises.last.sets.single.distanceKm, 5);
  });

  testWidgets('limits read true in pounds and miles', (tester) async {
    await _pump(tester);
    await _container.read(unitsProvider.notifier).set(Units.imperial);
    await tester.pumpAndSettle();
    await _add(tester, 'bench_press', 'bench');
    await _sets(tester, 0, [('1323', '5')]);
    await _save(tester);
    expect(find.text('Enter a weight from 0 to 1322 lb'), findsOneWidget);
    await _type(tester, 'weight_0_0', '1322');
    await _tap(tester, find.text('Running').first);
    await _type(tester, 'runDistance', '311');
    await _type(tester, 'runH', '40');
    await _save(tester);
    expect(find.textContaining('up to 310 mi'), findsOneWidget);
    await _type(tester, 'runH', '');
    await _type(tester, 'runDistance', '1');
    await _type(tester, 'runM', '3');
    await _type(tester, 'runS', '13');
    expect(find.textContaining('faster than 3:14 /mi'), findsOneWidget);
    await _type(tester, 'runS', '14');
    await _save(tester);
    expect(await _stored(), hasLength(1));
  });

  testWidgets('a speck of a distance does not break the pace', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Running').first);
    await _type(tester, 'runM', '25');
    await _type(tester, 'runDistance', '1e-307');
    expect(tester.takeException(), isNull);
    await _save(tester);
    expect(find.textContaining('Enter a distance'), findsOneWidget);
  });

  testWidgets('a past workout shows the volume at the weight of its date', (
    tester,
  ) async {
    await _pump(tester);
    final weights = BodyWeightRepository(_db);
    await weights.save(DateTime.utc(2026, 11), 80);
    await weights.save(DateTime.utc(2026, 12, 22), 92);
    await _add(tester, 'squat', 'squat');
    await _type(tester, 'reps_0_0', '10');
    expect(_text(tester, 'logVolume'), '644 kg');
    await _tap(tester, _key('logDate'));
    await tester.tap(find.text('1').last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(_text(tester, 'logVolume'), '560 kg');
    await _save(tester);
    expect((await _stored()).single.bodyweightKg, 80);
  });
}
