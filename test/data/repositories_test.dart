import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/data/character_repository.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/record_repository.dart';
import 'package:horsepower/data/snapshot_repository.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:horsepower/domain/personal_record.dart';
import 'package:horsepower/domain/user_stats.dart';
import 'package:horsepower/domain/workout.dart';

import 'test_database.dart';

Workout _workout(
  String id, {
  int day = 10,
  int hour = 8,
  String name = 'Push',
  List<WorkoutExercise>? exercises,
}) => Workout(
  id: id,
  name: name,
  date: DateTime.utc(2026, 12, day),
  createdAt: DateTime.utc(2026, 12, day, hour),
  notes: 'note',
  bodyweightKg: 92.5,
  age: 30,
  exercises:
      exercises ??
      [
        // Ids sort against the positions on purpose.
        WorkoutExercise(
          id: '$id-z',
          exerciseId: 'squat',
          sets: [
            WorkoutSet(id: '$id-z-9', weightKg: 100, reps: 5),
            WorkoutSet(id: '$id-z-1', weightKg: 110, reps: 3),
          ],
        ),
        WorkoutExercise(
          id: '$id-a',
          exerciseId: 'running',
          sets: [
            WorkoutSet(id: '$id-a-1', distanceKm: 5, durationSeconds: 1500),
          ],
        ),
        WorkoutExercise(id: '$id-m', exerciseId: 'plank', sets: []),
      ],
);

MedalTransaction _entry(String id, {String? periodKey}) => MedalTransaction(
  id: id,
  amount: 10,
  reason: MedalReason.workoutLogged,
  createdAt: DateTime.utc(2026, 12, 10),
  params: const {'n': 1, 'x': 'y'},
  periodKey: periodKey,
);

void main() {
  // The reopen test uses its own file next to the in-memory database.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late WorkoutRepository workouts;

  setUp(() {
    db = memoryDatabase();
    workouts = WorkoutRepository(db);
  });
  tearDown(() => db.close());

  Future<List<Workout>> all() => workouts.watchAll().first;

  test('saves, edits, soft-deletes and reads back a workout', () async {
    final w = _workout('w');
    await workouts.save(w);
    expect(await workouts.byId('w'), w);

    final edited = w.copyWith(
      name: 'Legs',
      notes: '',
      bodyweightKg: null,
      exercises: [
        w.exercises[1],
        w.exercises[0].copyWith(sets: [w.exercises[0].sets[1]]),
      ],
    );
    await workouts.save(edited);
    expect(await all(), [edited]);
    // Removed rows stay as tombstones for sync.
    final rows = await db.select(db.workoutSets).get();
    expect(rows.where((r) => r.deletedAt != null).map((r) => r.id), ['w-z-9']);

    await workouts.softDelete('w');
    expect(await workouts.byId('w'), isNull);
    expect(await all(), isEmpty);
    expect((await db.select(db.workouts).getSingle()).deletedAt, isNotNull);
  });

  test('keeps the order of exercises and sets, newest workout first', () async {
    await workouts.save(_workout('old', day: 1));
    await workouts.save(_workout('late', hour: 20));
    await workouts.save(_workout('early'));
    final list = await all();
    expect(list.map((w) => w.id), ['late', 'early', 'old']);
    expect(list.first, _workout('late', hour: 20));
  });

  test('stores the date as text', () async {
    await workouts.save(_workout('w'));
    expect((await db.select(db.workouts).getSingle()).date, '2026-12-10');
  });

  test('the stream follows changes to sets', () async {
    final names = workouts.watchAll().map(
      (l) => [for (final w in l) w.exercises.length],
    );
    final expectation = expectLater(
      names,
      emitsInOrder([
        <int>[],
        [3],
        [0],
      ]),
    );
    await pumpEventQueue();
    await workouts.save(_workout('w'));
    await pumpEventQueue();
    await workouts.save(_workout('w', exercises: []));
    await expectation;
  });

  test('survives reopening', () async {
    final dir = Directory.systemTemp.createTempSync('horsepower');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    var disk = memoryDatabase(NativeDatabase(file));
    await ProfileRepository(disk).save(sampleProfile);
    await WorkoutRepository(disk).save(_workout('w'));
    await disk.close();

    disk = memoryDatabase(NativeDatabase(file));
    addTearDown(disk.close);
    expect(await ProfileRepository(disk).load(), sampleProfile);
    expect(await WorkoutRepository(disk).byId('w'), _workout('w'));
    // The catalog upsert on the second open adds nothing twice.
    expect(
      await disk.select(disk.exercises).get(),
      hasLength(exerciseCatalog.length),
    );
  });

  test('keeps one profile', () async {
    final profiles = ProfileRepository(db);
    expect(await profiles.load(), isNull);
    await profiles.save(sampleProfile);
    await profiles.save(sampleProfile.copyWith(weightKg: 90));
    expect((await profiles.load())!.weightKg, 90);
    final other = sampleProfile.copyWith(id: 'profile-2');
    await profiles.save(other);
    expect(await profiles.watch().first, other);
  });

  test('replaces records', () async {
    await workouts.save(_workout('w'));
    final records = RecordRepository(db);
    final squat = PersonalRecord(
      id: 'squat:w',
      type: RecordType.squat,
      value: 110,
      workoutId: 'w',
      achievedOn: DateTime.utc(2026, 12, 10),
      bodyweightKg: 92.5,
      weightClass: WeightClass.from90to100,
      ageGroup: AgeGroup.from30to34,
      previousValue: 100,
      setId: 'w-z-1',
    );
    final run = squat.copyWith(
      id: 'longestRun:w',
      type: RecordType.longestRun,
      value: 5,
    );
    await records.replaceAll([squat, run]);
    expect(await records.watch().first, unorderedEquals([squat, run]));
    await records.replaceAll([squat.copyWith(value: 120)]);
    expect(await records.watch().first, [squat.copyWith(value: 120)]);
  });

  test('refuses a repeated (reason, period key)', () async {
    final ledger = LedgerRepository(db);
    // Entries without a period key never clash.
    await ledger.append([_entry('a'), _entry('b')]);
    await ledger.append([_entry('c', periodKey: 'w')]);
    await expectLater(
      ledger.append([_entry('d'), _entry('e', periodKey: 'w')]),
      throwsA(isA<SqliteException>()),
    );
    expect(await ledger.watch().first, [
      _entry('a'),
      _entry('b'),
      _entry('c', periodKey: 'w'),
    ]);
  });

  test('owns, equips and unequips items', () async {
    final character = CharacterRepository(db);
    await character.own('iron_shirt');
    await character.own('iron_shirt');
    await character.equip(CharacterSlot.shirt, 'iron_shirt');
    await character.equip(CharacterSlot.shirt, 'other_shirt');
    await character.equip(CharacterSlot.belt, 'belt');
    await character.unequip(CharacterSlot.belt);
    final c = await character.watch().first;
    expect(c.ownedItemIds, ['iron_shirt']);
    expect(c.equipped, {CharacterSlot.shirt: 'other_shirt'});
    await character.equip(CharacterSlot.belt, 'belt');
    expect(
      (await character.watch().first).equipped[CharacterSlot.belt],
      'belt',
    );
  });

  test('returns snapshots oldest first', () async {
    final snapshots = SnapshotRepository(db);
    UserStats stats(String id, int day) => UserStats(
      id: id,
      strength: 1,
      cardio: 2,
      endurance: 3,
      consistency: 4,
      volume: 5,
      muscleBalance: 6,
      overall: 7,
      computedAt: DateTime.utc(2026, 12, day),
    );
    await snapshots.add(stats('b', 2), workoutId: 'w');
    await snapshots.add(stats('a', 1));
    expect(await snapshots.watch().first, [stats('a', 1), stats('b', 2)]);
  });

  test('reset empties every user table and keeps the catalog', () async {
    await ProfileRepository(db).save(sampleProfile);
    await workouts.save(_workout('w'));
    await LedgerRepository(db).append([_entry('a')]);
    await CharacterRepository(db).own('x');
    await CharacterRepository(db).equip(CharacterSlot.shirt, 'x');
    await db.reset();
    for (final table in db.allTables) {
      expect(
        await db.select(table).get(),
        table == db.exercises ? isNotEmpty : isEmpty,
        reason: table.actualTableName,
      );
    }
  });

  test('foreign keys are on', () async {
    await expectLater(
      workouts.save(
        _workout(
          'w',
          exercises: [
            const WorkoutExercise(id: 'e', exerciseId: 'nope', sets: []),
          ],
        ),
      ),
      throwsA(isA<SqliteException>()),
    );
    expect(await all(), isEmpty);
  });

  test('providers follow the overridden database', () async {
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    final sub = container.listen(profileProvider, (_, _) {});
    await container.read(profileRepositoryProvider).save(sampleProfile);
    await pumpEventQueue();
    expect(sub.read().value, sampleProfile);
  });
}
