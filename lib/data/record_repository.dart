import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/domain/date_only.dart';
import 'package:horsepower/domain/personal_record.dart';

const _date = DateOnlyConverter();

class RecordRepository {
  RecordRepository(this._db);

  final AppDatabase _db;

  /// Oldest first.
  Stream<List<PersonalRecord>> watch() {
    final query = _db.select(_db.personalRecords)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.asc(t.achievedOn),
        (t) => OrderingTerm.asc(t.rowId),
      ]);
    return query.watch().map((rows) => rows.map(_toModel).toList());
  }

  /// Records are derived from the history, so they are replaced as a whole.
  Future<void> replaceAll(List<PersonalRecord> records) => _db.transaction(
    () async {
      final now = DateTime.now().toUtc();
      await (_db.update(
        _db.personalRecords,
      )..where((t) => t.deletedAt.isNull())).write(
        PersonalRecordsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );
      for (final r in records) {
        await _db
            .into(_db.personalRecords)
            .insertOnConflictUpdate(
              PersonalRecordsCompanion.insert(
                id: r.id,
                type: r.type,
                value: r.value,
                workoutId: r.workoutId,
                achievedOn: _date.toJson(r.achievedOn),
                bodyweightKg: r.bodyweightKg,
                weightClass: r.weightClass,
                ageGroup: r.ageGroup,
                previousValue: Value(r.previousValue),
                setId: Value(r.setId),
                isEstimate: r.isEstimate,
                updatedAt: now,
                deletedAt: const Value(null),
              ),
            );
      }
    },
  );

  static PersonalRecord _toModel(RecordRow r) => PersonalRecord(
    id: r.id,
    type: r.type,
    value: r.value,
    workoutId: r.workoutId,
    achievedOn: _date.fromJson(r.achievedOn),
    bodyweightKg: r.bodyweightKg,
    weightClass: r.weightClass,
    ageGroup: r.ageGroup,
    previousValue: r.previousValue,
    setId: r.setId,
    isEstimate: r.isEstimate,
  );
}

final recordRepositoryProvider = Provider<RecordRepository>(
  (ref) => RecordRepository(ref.watch(databaseProvider)),
);

final recordsProvider = StreamProvider<List<PersonalRecord>>(
  (ref) => ref.watch(recordRepositoryProvider).watch(),
);
