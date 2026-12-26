import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/domain/user_stats.dart';

/// Stats over time.
class SnapshotRepository {
  SnapshotRepository(this._db);

  final AppDatabase _db;

  /// Oldest first.
  Stream<List<UserStats>> watch() {
    final query = _db.select(_db.statSnapshots)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.asc(t.computedAt),
        (t) => OrderingTerm.asc(t.rowId),
      ]);
    return query.watch().map((rows) => rows.map(_toModel).toList());
  }

  Future<void> add(UserStats s, {String? workoutId}) => _db
      .into(_db.statSnapshots)
      .insert(
        StatSnapshotsCompanion.insert(
          id: s.id,
          strength: s.strength,
          cardio: s.cardio,
          endurance: s.endurance,
          consistency: s.consistency,
          volume: s.volume,
          muscleBalance: s.muscleBalance,
          overall: s.overall,
          computedAt: s.computedAt.toUtc(),
          workoutId: Value(workoutId),
          updatedAt: DateTime.now().toUtc(),
        ),
      );

  static UserStats _toModel(SnapshotRow r) => UserStats(
    id: r.id,
    strength: r.strength,
    cardio: r.cardio,
    endurance: r.endurance,
    consistency: r.consistency,
    volume: r.volume,
    muscleBalance: r.muscleBalance,
    overall: r.overall,
    computedAt: r.computedAt,
  );
}

final snapshotRepositoryProvider = Provider<SnapshotRepository>(
  (ref) => SnapshotRepository(ref.watch(databaseProvider)),
);

final snapshotsProvider = StreamProvider<List<UserStats>>(
  (ref) => ref.watch(snapshotRepositoryProvider).watch(),
);
