import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/app.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/app/router.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:horsepower/domain/workout.dart';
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

String _text(WidgetTester tester, String key) =>
    tester.widget<Text>(_key(key)).data!;

void main() {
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
    Future<void> see(String text) => tester.scrollUntilVisible(
      find.textContaining(text).first,
      150,
      scrollable: scroll,
    );
    await see('3+ exercises bonus');
    await see('Personal record bonus');
    await see('— → 90 kg');
    await see('0 → 21 (+21)'); // strength: 90 * 0.28 / 1.2
    expect(find.text('New division: Bronze'), findsWidgets);
    await see('Done');
    expect(_container.read(medalBalanceProvider), 50);
    expect(_container.read(statsProvider).strength, 21);
    expect(
      _container.read(standingRecordsProvider)[RecordType.benchPress]?.value,
      90,
    );
    expect(await _db.select(_db.statSnapshots).get(), hasLength(1));

    // Done returns to an empty form.
    await _tap(tester, find.text('Done'));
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
    await _tap(tester, find.text('Done'));
    final first = (await _stored()).single;
    final balance = _container.read(medalBalanceProvider);

    await _add(tester, 'bench_press', 'bench');
    await _sets(tester, 0, [('100', '3')]);
    await _type(tester, 'logName', 'Heavy');
    await _save(tester);
    await _tap(tester, find.text('Done'));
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
    await _tap(tester, find.text('Done'));
    expect(find.textContaining('82.5 kg  × 10'), findsOneWidget);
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
    await _tap(tester, find.text('Done'));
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
}
