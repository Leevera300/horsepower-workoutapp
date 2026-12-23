import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
