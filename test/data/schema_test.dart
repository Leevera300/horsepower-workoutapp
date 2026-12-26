import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/data/body_weight_repository.dart';
import 'package:horsepower/data/database.dart';

import 'generated/schema.dart';

// After a schema change: bump schemaVersion, then
//   dart run drift_dev schema dump lib/data/database.dart drift_schemas/
//   dart run drift_dev schema generate drift_schemas/ test/data/generated/
void main() {
  test('a fresh database matches the exported schema', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final verifier = SchemaVerifier(GeneratedHelper());
    await verifier.migrateAndValidate(db, db.schemaVersion);
  });

  test('a database from version 1 is brought up to date', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final db = AppDatabase(await verifier.startAt(1));
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);
  });

  test('the weight of a version 2 profile starts the weight history', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(2);
    addTearDown(schema.close);
    final updated = DateTime(2026, 12, 20, 12).toUtc().toIso8601String();
    schema.rawDatabase.execute(
      'INSERT INTO profile (id, updated_at, name, gender, age, height_cm, '
      'weight_kg, goal, training_experience, equipment, created_at) '
      "VALUES ('p', '$updated', 'Alex', 'male', 30, 178, 92, 'strength', "
      "'intermediate', '[]', '$updated')",
    );
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, db.schemaVersion);
    expect(await BodyWeightRepository(db).watch().first, [
      (date: DateTime.utc(2026, 12, 20), kg: 92.0),
    ]);
  });
}
