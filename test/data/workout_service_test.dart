import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/record_repository.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/data/workout_service.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:horsepower/domain/workout.dart';

import 'test_database.dart';

Workout _bench(String id, double kg, {int day = 22}) => Workout(
  id: id,
  name: id,
  date: DateTime.utc(2026, 12, day),
  createdAt: DateTime.utc(2026, 12, 22, 1),
  exercises: [
    WorkoutExercise(
      id: 'e-$id',
      exerciseId: 'bench_press',
      sets: [WorkoutSet(id: 's-$id', weightKg: kg, reps: 5)],
    ),
  ],
);

void main() {
  late AppDatabase db;
  late WorkoutService service;
  setUp(() {
    db = memoryDatabase();
    service = WorkoutService(db, () => DateTime(2026, 12, 22, 12));
  });
  tearDown(() => db.close());

  test('saves without a profile', () async {
    final s = await service.save(_bench('a', 80));
    expect(s.workout.bodyweightKg, isNull);
    expect(s.records, isNotEmpty);
    await service.delete('a');
    expect(await RecordRepository(db).watch().first, isEmpty);
    expect(medalBalance(await LedgerRepository(db).load()), 0);
  });

  test('an edit keeps bodyweight and age; reports old -> new', () async {
    await ProfileRepository(db).save(sampleProfile);
    await service.save(_bench('a', 80, day: 21));
    await ProfileRepository(db)
        .save(sampleProfile.copyWith(weightKg: 70, age: 40));
    final b = await service.save(_bench('b', 90));
    expect(b.workout.bodyweightKg, 70);
    final record = b.records.firstWhere((r) => r.type == RecordType.benchPress);
    expect((record.previousValue, record.value), (80, 90));
    expect(b.after.strength, greaterThan(b.before.strength));

    final edited = await service.save(_bench('a', 100, day: 21));
    expect(edited.workout.bodyweightKg, 92);
    expect(edited.workout.age, 30);
    // b no longer holds a record, so its bonus is reversed.
    expect(
      edited.medals.map((m) => (m.reason, m.amount)),
      contains((MedalReason.reversal, -20)),
    );
    expect(await WorkoutRepository(db).load(), hasLength(2));
  });

  test('a record added to the past names the one it replaces', () async {
    await service.save(_bench('a', 80));
    final b = await service.save(_bench('b', 90, day: 1));
    final record = b.records.firstWhere((r) => r.type == RecordType.benchPress);
    expect((record.previousValue, record.value), (80, 90));
    // Weaker and in the past: no record and no bonus.
    final c = await service.save(_bench('c', 60, day: 10));
    expect(c.records, isEmpty);
    expect(c.medals.map((m) => m.amount), [20]);
  });

  test('says beforehand what deleting costs', () async {
    await ProfileRepository(db).save(sampleProfile);
    await service.save(_bench('a', 80));
    final before = medalBalance(await LedgerRepository(db).load());
    expect(before, 40);
    expect(await service.medalsLostByDelete('a'), 40);
    // Asking changes nothing.
    expect(medalBalance(await LedgerRepository(db).load()), before);
    await service.delete('a');
    expect(medalBalance(await LedgerRepository(db).load()), 0);
  });
}
