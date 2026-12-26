import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/app.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/app/router.dart';
import 'package:horsepower/data/character_repository.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/record_repository.dart';
import 'package:horsepower/data/shop_service.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/data/workout_service.dart';
import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:horsepower/domain/records.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/log/log_draft.dart';
import 'package:horsepower/l10n/app_localizations_en.dart';
import 'package:horsepower/shared/medal_reason.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/test_database.dart';

DateTime _now = DateTime(2026, 12, 22, 12);

Workout _workout(
  String id, {
  int day = 22,
  String exercise = 'bench_press',
  double kg = 80,
  String notes = '',
}) => Workout(
  id: id,
  name: id,
  date: DateTime.utc(2026, 12, day),
  createdAt: DateTime.utc(2026, 12, day, 1),
  notes: notes,
  exercises: [
    WorkoutExercise(
      id: 'e-$id',
      exerciseId: exercise,
      sets: [WorkoutSet(id: 's-$id', weightKg: kg, reps: 5)],
    ),
  ],
);

class _BrokenDatabase extends AppDatabase {
  _BrokenDatabase()
    : super(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );

  @override
  Future<void> reset() async => throw StateError('reset');
}

class _Service extends WorkoutService {
  _Service(AppDatabase db, {this.fail = false, this.hold})
    : super(db, () => _now);

  final bool fail;
  final Completer<void>? hold;

  @override
  Future<void> delete(String id) async {
    if (fail) throw StateError('delete');
    await super.delete(id);
    await hold?.future;
  }
}

class _BrokenShop extends ShopService {
  _BrokenShop(AppDatabase db)
    : super(db, CharacterRepository(db), LedgerRepository(db), () => _now);

  @override
  Future<void> equip(CharacterItem item) async => throw StateError('equip');

  @override
  Future<void> unequip(CharacterSlot slot) async => throw StateError('unequip');

  @override
  Future<void> buy(CharacterItem item) async => throw StateError('buy');
}

late ProviderContainer _container;
GoRouter get _router => _container.read(routerProvider);

Future<AppDatabase> _pump(
  WidgetTester tester, {
  AppDatabase? database,
  List<Override> Function(AppDatabase db)? overrides,
  Future<void> Function(AppDatabase db)? seed,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'locale': 'en'});
  final prefs = await SharedPreferences.getInstance();
  final db = database ?? memoryDatabase();
  addTearDown(db.close);
  await ProfileRepository(db).save(sampleProfile);
  await seed?.call(db);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        initialProfileProvider.overrideWithValue(sampleProfile),
        clockProvider.overrideWithValue(() => _now),
        ...?overrides?.call(db),
      ],
      child: const HorsePowerApp(),
    ),
  );
  settle ? await tester.pumpAndSettle() : await tester.pump();
  _container = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
  return db;
}

Future<void> _go(WidgetTester tester, String path) async {
  unawaited(_router.push(path));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  final field = find.byKey(Key(key));
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

Future<void> _addRun(WidgetTester tester) async {
  await _tap(tester, find.text('Running'));
  await _type(tester, 'runDistance', '5');
  await _type(tester, 'runM', '30');
}

const _failed = "That didn't work. Try again.";

void main() {
  setUp(() => _now = DateTime(2026, 12, 22, 12));

  group('today', () {
    testWidgets('rolls over at local midnight while open', (tester) async {
      _now = DateTime(2026, 12, 22, 23, 59);
      await _pump(tester);
      _container.listen(todayProvider, (_, _) {});
      _now = DateTime(2026, 12, 23, 0, 0, 30);
      await tester.pump(const Duration(minutes: 2));
      expect(_container.read(todayProvider), DateTime.utc(2026, 12, 23));
    });

    testWidgets('a default date is taken at save', (tester) async {
      final db = await _pump(tester);
      _router.go('/log');
      await tester.pumpAndSettle();
      await _addRun(tester);
      _now = DateTime(2026, 12, 23, 8);
      await _tap(tester, find.text('Save Workout'));
      final saved = (await WorkoutRepository(db).load()).single;
      expect(saved.date, DateTime.utc(2026, 12, 23));
    });

    testWidgets('the picker refreshes, and a picked date stays', (
      tester,
    ) async {
      final db = await _pump(tester);
      _router.go('/log');
      await tester.pumpAndSettle();
      await _addRun(tester);
      _now = DateTime(2026, 12, 23, 8);
      await _tap(tester, find.byKey(const Key('logDate')));
      expect(_container.read(todayProvider), DateTime.utc(2026, 12, 23));
      await _tap(tester, find.text('OK'));
      _now = DateTime(2026, 12, 24, 8);
      await _tap(tester, find.text('Save Workout'));
      final saved = (await WorkoutRepository(db).load()).single;
      expect(saved.date, DateTime.utc(2026, 12, 23));
    });
  });

  group('failures show a message', () {
    testWidgets('delete', (tester) async {
      await _pump(
        tester,
        seed: (db) => WorkoutRepository(db).save(_workout('Heavy')),
        overrides: (db) => [
          workoutServiceProvider.overrideWithValue(_Service(db, fail: true)),
        ],
      );
      await _go(tester, '/workout/Heavy');
      await _tap(tester, find.text('Delete'));
      await _tap(tester, find.byKey(const Key('confirmDelete')));
      expect(tester.takeException(), isStateError);
      expect(find.text(_failed), findsOneWidget);
      expect(find.text('Heavy'), findsOneWidget);
    });

    testWidgets('reset', (tester) async {
      await _pump(tester, database: _BrokenDatabase());
      await _go(tester, '/settings');
      await tester.drag(find.byType(ListView).last, const Offset(0, -1000));
      await tester.pumpAndSettle();
      await _tap(tester, find.byIcon(Icons.delete_forever));
      await _tap(tester, find.byKey(const Key('settingsResetConfirm')));
      expect(tester.takeException(), isStateError);
      expect(find.text(_failed), findsOneWidget);
    });

    testWidgets('equip, unequip and buy', (tester) async {
      await _pump(
        tester,
        seed: (db) => LedgerRepository(db).append([
          MedalTransaction(
            id: 'seed',
            amount: 1000,
            reason: MedalReason.workoutLogged,
            createdAt: DateTime.utc(2026, 12, 2),
          ),
        ]),
        overrides: (db) => [
          shopServiceProvider.overrideWithValue(_BrokenShop(db)),
        ],
      );
      _router.go('/character');
      await tester.pumpAndSettle();
      Future<void> check() async {
        expect(tester.takeException(), isStateError);
        expect(find.text(_failed), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }

      await _tap(tester, find.text('Owned'));
      await _tap(tester, find.text('Unequip').first);
      await check();
      await _tap(tester, find.text('Shop'));
      await _tap(tester, find.text('Buy').first);
      await _tap(tester, find.byKey(const Key('characterBuyConfirm')));
      await check();
    });
  });

  test('replaceAll keeps unchanged rows untouched', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final history = [_workout('a', day: 21), _workout('b', kg: 90)];
    await WorkoutRepository(db).save(history[0]);
    await WorkoutRepository(db).save(history[1]);
    final events = replayRecords(
      history,
      fallbackBodyweightKg: 80,
      fallbackAge: 30,
    );
    final records = RecordRepository(db);
    await records.replaceAll(events);
    final old = DateTime.utc(2020);
    await db
        .update(db.personalRecords)
        .write(PersonalRecordsCompanion(updatedAt: Value(old)));

    final changed = events.last.copyWith(value: events.last.value + 1);
    final dropped = events[events.length - 2];
    await records.replaceAll([...events.take(events.length - 2), changed]);
    final rows = {
      for (final r in await db.select(db.personalRecords).get()) r.id: r,
    };
    expect(rows[events.first.id]!.updatedAt.isAtSameMomentAs(old), isTrue);
    expect(rows[changed.id]!.value, changed.value);
    expect(rows[changed.id]!.updatedAt.isAfter(old), isTrue);
    expect(rows[dropped.id]!.deletedAt, isNotNull);
    // A removed record can come back.
    await records.replaceAll(events);
    expect(await records.watch().first, hasLength(events.length));
  });

  group('summary records', () {
    late AppDatabase db;
    late WorkoutService service;
    setUp(() {
      db = memoryDatabase();
      service = WorkoutService(db, () => _now);
    });
    tearDown(() => db.close());

    test('an edit of only the notes lists none', () async {
      await service.save(_workout('a', day: 21));
      await service.save(_workout('b', kg: 90));
      final s = await service.save(_workout('b', kg: 90, notes: 'good'));
      expect(s.records, isEmpty);
    });

    test('weekly types and streak show the standing value', () async {
      await service.save(_workout('later'));
      await service.save(_workout('first', day: 20));
      // Fills the gap: the streak belongs to the later workout.
      final s = await service.save(_workout('gap', day: 21));
      final standing = currentRecords(await RecordRepository(db).watch().first);
      for (final type in [
        RecordType.longestStreak,
        RecordType.mostWeeklyVolume,
      ]) {
        final listed = s.records.singleWhere((r) => r.type == type);
        expect(listed.value, standing[type]!.value, reason: type.name);
      }
    });
  });

  group('input limits', () {
    InputError? error(
      String exercise, {
      String weight = '',
      String reps = '',
      String distance = '',
      String time = '',
    }) {
      final set = SetDraft()
        ..weight.text = weight
        ..reps.text = reps
        ..distance.text = distance
        ..time.text = time;
      final draft = WorkoutDraft()
        ..exercises.add(ExerciseDraft(exercise, sets: [set]));
      addTearDown(draft.dispose);
      return draft.read().errors[set];
    }

    test('sets', () {
      expect(error('bench_press', weight: '600', reps: '1000'), isNull);
      expect(
        error('bench_press', weight: '600.5', reps: '5'),
        InputError.weight,
      );
      expect(error('bench_press', weight: '80', reps: '1001'), InputError.reps);
      expect(error('plank', reps: '18000'), isNull);
      expect(error('plank', reps: '18001'), InputError.seconds);
      expect(error('cycling', distance: '500', time: '48:00:00'), isNull);
      expect(
        error('cycling', distance: '501', time: '30'),
        InputError.distance,
      );
      expect(error('cycling', distance: '0', time: '30'), InputError.distance);
      expect(error('cycling', time: '48:00:01'), InputError.time);
      // No pace limit for cycling.
      expect(error('cycling', distance: '40', time: '60'), isNull);
    });

    test('running', () {
      DraftResult run(String km, {String h = '', String m = ''}) {
        final draft = WorkoutDraft()
          ..runDistance.text = km
          ..runHours.text = h
          ..runMinutes.text = m;
        addTearDown(draft.dispose);
        return draft.read();
      }

      expect(run('5', m: '10').exercises, hasLength(1));
      expect(run('5', m: '9').runTime, InputError.pace);
      expect(run('5', m: '9').exercises, isEmpty);
      expect(run('501', h: '40').runDistance, InputError.distance);
      expect(run('100', h: '49').runTime, InputError.duration);
    });

    testWidgets('are shown inline, also on an edit', (tester) async {
      await _pump(
        tester,
        seed: (db) => WorkoutRepository(db).save(_workout('Old', kg: 800)),
      );
      await _go(tester, '/workout/Old/edit');
      await _tap(tester, find.text('Save Workout'));
      expect(find.text('Enter a weight from 0 to 600 kg'), findsOneWidget);
    });
  });

  testWidgets('the set tick and the text fields have labels', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      seed: (db) => WorkoutRepository(db).save(_workout('Old')),
    );
    await _go(tester, '/workout/Old/edit');
    expect(
      tester.getSemantics(find.byKey(const Key('done_0_0'))),
      isSemantics(label: 'Set 1', isChecked: true, tooltip: 'Done'),
    );
    for (final (key, label) in [
      ('logName', 'Workout Name'),
      ('logNotes', 'Notes (Optional)'),
    ]) {
      expect(
        tester.getSemantics(find.byKey(Key(key))).label,
        contains(label),
        reason: key,
      );
    }
    handle.dispose();
  });

  testWidgets('rankings filters follow a profile change', (tester) async {
    final db = await _pump(tester);
    _router.go('/rankings');
    await tester.pumpAndSettle();
    Finder filter(String s) => find.textContaining(s, findRichText: true);
    expect(filter('Gender: Male'), findsOneWidget);
    await ProfileRepository(db)
        .save(sampleProfile.copyWith(gender: Gender.female, weightKg: 62));
    await tester.pumpAndSettle();
    expect(filter('Gender: Female'), findsOneWidget);
    expect(filter('60'), findsWidgets);
  });

  group('workout detail', () {
    Future<Completer<void>> start(WidgetTester tester) async {
      final hold = Completer<void>();
      await _pump(
        tester,
        seed: (db) => WorkoutRepository(db).save(_workout('Heavy')),
        overrides: (db) => [
          workoutServiceProvider.overrideWithValue(_Service(db, hold: hold)),
        ],
      );
      await _go(tester, '/history');
      await _go(tester, '/workout/Heavy');
      await _tap(tester, find.text('Delete'));
      await _tap(tester, find.byKey(const Key('confirmDelete')));
      return hold;
    }

    testWidgets('keeps the workout while deleting', (tester) async {
      final hold = await start(tester);
      expect(find.text('This workout no longer exists.'), findsNothing);
      expect(find.text('Heavy'), findsOneWidget);
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.text('No workouts yet'), findsOneWidget);
    });

    testWidgets('does not pop another route', (tester) async {
      final hold = await start(tester);
      await _go(tester, '/settings');
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.straighten), findsOneWidget);
    });
  });

  group('loading', () {
    testWidgets('no empty state before the first values', (tester) async {
      final never = StreamController<List<Workout>>();
      addTearDown(never.close);
      await _pump(
        tester,
        settle: false,
        overrides: (_) => [
          workoutsProvider.overrideWith((ref) => never.stream),
        ],
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('No workouts yet'), findsNothing);
    });

    testWidgets('an error shows a message', (tester) async {
      await _pump(
        tester,
        settle: false,
        overrides: (_) => [
          ledgerProvider.overrideWith((ref) => Stream.error(StateError('x'))),
        ],
      );
      await tester.pump(const Duration(milliseconds: 10));
      expect(
        find.text('Could not load your data. Restart the app.'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });
  });

  test('an award earned again is not a correction', () {
    MedalTransaction reversal(int amount) => MedalTransaction(
      id: 'r',
      amount: amount,
      reason: MedalReason.reversal,
      createdAt: DateTime.utc(2026),
      params: const {'reason': 'workoutLogged'},
    );
    final l = AppLocalizationsEn();
    expect(medalReasonText(l, reversal(20)), isNot(startsWith('Correction')));
    expect(medalReasonText(l, reversal(-20)), startsWith('Correction'));
  });

  test('a time typed without colons', () {
    expect(parseDuration('30'), 30 * 60);
    expect(parseDuration('130'), 130 * 60);
    expect(parseDuration('2530'), 25 * 60 + 30);
    expect(parseDuration('10530'), 3600 + 5 * 60 + 30);
    expect(parseDuration('010530'), 3600 + 5 * 60 + 30);
    expect(parseDuration('2575'), isNull);
    expect(parseDuration('25:30'), 25 * 60 + 30);
  });

  test('one distance format', () {
    final l = AppLocalizationsEn();
    expect(formatKm(l, 5), '5 km');
    expect(formatKm(l, 6.2), '6.2 km');
    expect(formatKm(l, 6.25), '6.25 km');
    expect(formatKm(l, 5.4500000000000002), '5.45 km');
  });

  testWidgets("Home's hero wears the equipped items", (tester) async {
    await _pump(
      tester,
      seed: (db) async {
        final characters = CharacterRepository(db);
        for (final (slot, id) in [
          (CharacterSlot.background, 'bg_arena'),
          (CharacterSlot.frame, 'frame_gold'),
          (CharacterSlot.badge, 'badge_founder'),
        ]) {
          await characters.own(id);
          await characters.equip(slot, id);
        }
      },
    );
    final stage = find.byKey(const Key('homeStage'));
    for (final f in [
      find.byKey(const Key('characterBackground')),
      find.byKey(const ValueKey('characterWorn_badge_founder')),
    ]) {
      expect(find.descendant(of: stage, matching: f), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
