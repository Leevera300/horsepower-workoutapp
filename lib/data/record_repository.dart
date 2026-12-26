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
  /// Only rows that differ are written: sync goes by `updated_at`.
  Future<void> replaceAll(List<PersonalRecord> records) =>
      _db.transaction(() async {
        final now = DateTime.now().toUtc();
        final stored = {
          for (final r in await _db.select(_db.personalRecords).get()) r.id: r,
        };
        final changed = [
          for (final r in records)
            if (stored[r.id] case final row
                when row == null || row.deletedAt != null || _toModel(row) != r)
              r,
        ];
        final kept = {for (final r in records) r.id};
        final removed = [
          for (final row in stored.values)
            if (row.deletedAt == null && !kept.contains(row.id)) row.id,
        ];
        await _db.batch((batch) {
          batch.insertAllOnConflictUpdate(_db.personalRecords, [
            for (final r in changed) _toRow(r, now),
          ]);
          if (removed.isNotEmpty) {
            batch.update(
              _db.personalRecords,
              PersonalRecordsCompanion(
                deletedAt: Value(now),
                updatedAt: Value(now),
              ),
              where: (t) => t.id.isIn(removed),
            );
          }
        });
      });

  static PersonalRecordsCompanion _toRow(PersonalRecord r, DateTime now) =>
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
