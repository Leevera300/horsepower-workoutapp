import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/domain/date_only.dart';
import 'package:horsepower/domain/workout.dart';

const _date = DateOnlyConverter();

class WorkoutRepository {
  WorkoutRepository(this._db);

  final AppDatabase _db;

  /// Newest first, by date and then creation time.
  Stream<List<Workout>> watchAll() => _query().watch().map(_toModels);

  /// Every workout, newest first.
  Future<List<Workout>> load() async => _toModels(await _query().get());

  Future<Workout?> byId(String id) async =>
      _toModels(await _query(id).get()).firstOrNull;

  /// Inserts the workout or replaces all of it. Exercises and sets no longer
  /// in it are soft-deleted.
  Future<void> save(Workout w) => _db.transaction(() async {
    final now = DateTime.now().toUtc();
    await _db
        .into(_db.workouts)
        .insertOnConflictUpdate(
          WorkoutsCompanion.insert(
            id: w.id,
            name: w.name,
            date: _date.toJson(w.date),
            createdAt: w.createdAt.toUtc(),
            notes: w.notes,
            bodyweightKg: Value(w.bodyweightKg),
            age: Value(w.age),
            updatedAt: now,
            deletedAt: const Value(null),
          ),
        );

    final oldExercises = _db.selectOnly(_db.workoutExercises)
      ..addColumns([_db.workoutExercises.id])
      ..where(_db.workoutExercises.workoutId.equals(w.id));
    await (_db.update(_db.workoutSets)..where(
          (t) =>
              t.workoutExerciseId.isInQuery(oldExercises) &
              t.deletedAt.isNull(),
        ))
        .write(
          WorkoutSetsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
        );
    await (_db.update(
      _db.workoutExercises,
    )..where((t) => t.workoutId.equals(w.id) & t.deletedAt.isNull())).write(
      WorkoutExercisesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );

    for (final (i, e) in w.exercises.indexed) {
      await _db
          .into(_db.workoutExercises)
          .insertOnConflictUpdate(
            WorkoutExercisesCompanion.insert(
              id: e.id,
              workoutId: w.id,
              exerciseId: e.exerciseId,
              position: i,
              updatedAt: now,
              deletedAt: const Value(null),
            ),
          );
      for (final (j, s) in e.sets.indexed) {
        await _db
            .into(_db.workoutSets)
            .insertOnConflictUpdate(
              WorkoutSetsCompanion.insert(
                id: s.id,
                workoutExerciseId: e.id,
                position: j,
                weightKg: Value(s.weightKg),
                reps: Value(s.reps),
                distanceKm: Value(s.distanceKm),
                durationSeconds: Value(s.durationSeconds),
                updatedAt: now,
                deletedAt: const Value(null),
              ),
            );
      }
    }
  });

  Future<void> softDelete(String id) {
    final now = DateTime.now().toUtc();
    return (_db.update(_db.workouts)..where((t) => t.id.equals(id))).write(
      WorkoutsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }

  /// One joined query, so that the stream follows all three tables.
  JoinedSelectStatement<HasResultSet, dynamic> _query([String? id]) {
    final w = _db.workouts;
    final e = _db.workoutExercises;
    final s = _db.workoutSets;
    final query = _db.select(w).join([
      leftOuterJoin(e, e.workoutId.equalsExp(w.id) & e.deletedAt.isNull()),
      leftOuterJoin(
        s,
        s.workoutExerciseId.equalsExp(e.id) & s.deletedAt.isNull(),
      ),
    ])..where(w.deletedAt.isNull());
    if (id != null) query.where(w.id.equals(id));
    return query..orderBy([
      OrderingTerm.desc(w.date),
      OrderingTerm.desc(w.createdAt),
      OrderingTerm.asc(w.id),
      OrderingTerm.asc(e.position),
      OrderingTerm.asc(s.position),
    ]);
  }

  List<Workout> _toModels(List<TypedResult> rows) {
    // Maps keep insertion order, which is the query order.
    final workouts = <String, WorkoutRow>{};
    final exercises = <String, Map<String, WorkoutExerciseRow>>{};
    final sets = <String, List<WorkoutSet>>{};
    for (final row in rows) {
      final w = row.readTable(_db.workouts);
      workouts[w.id] = w;
      final e = row.readTableOrNull(_db.workoutExercises);
      if (e == null) continue;
      (exercises[w.id] ??= {})[e.id] = e;
      final s = row.readTableOrNull(_db.workoutSets);
      if (s == null) continue;
      (sets[e.id] ??= []).add(
        WorkoutSet(
          id: s.id,
          weightKg: s.weightKg,
          reps: s.reps,
          distanceKm: s.distanceKm,
          durationSeconds: s.durationSeconds,
        ),
      );
    }
    return [
      for (final w in workouts.values)
        Workout(
          id: w.id,
          name: w.name,
          date: _date.fromJson(w.date),
          createdAt: w.createdAt,
          notes: w.notes,
          bodyweightKg: w.bodyweightKg,
          age: w.age,
          exercises: [
            for (final e
                in exercises[w.id]?.values ?? const <WorkoutExerciseRow>[])
              WorkoutExercise(
                id: e.id,
                exerciseId: e.exerciseId,
                sets: sets[e.id] ?? [],
              ),
          ],
        ),
    ];
  }
}

final workoutRepositoryProvider = Provider<WorkoutRepository>(
  (ref) => WorkoutRepository(ref.watch(databaseProvider)),
);

final workoutsProvider = StreamProvider<List<Workout>>(
  (ref) => ref.watch(workoutRepositoryProvider).watchAll(),
);
