import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/exercise.dart';

part 'database.g.dart';

/// Columns of every user table; sync (#30) relies on them.
mixin UserTable on Table {
  TextColumn get id => text()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ProfileRow')
class Profiles extends Table with UserTable {
  @override
  String get tableName => 'profile';

  TextColumn get name => text()();
  TextColumn get gender => textEnum<Gender>()();
  IntColumn get age => integer()();
  RealColumn get heightCm => real()();
  RealColumn get weightKg => real()();
  TextColumn get goal => textEnum<TrainingGoal>()();
  TextColumn get trainingExperience => textEnum<TrainingExperience>()();

  /// JSON list of [Equipment] names.
  TextColumn get equipment => text()();
  DateTimeColumn get createdAt => dateTime()();
}

/// The exercise catalog, rewritten from code on every open.
@DataClassName('ExerciseRow')
class Exercises extends Table {
  TextColumn get id => text()();
  TextColumn get tracking => textEnum<ExerciseTracking>()();
  TextColumn get category => textEnum<ExerciseCategory>()();
  TextColumn get lift => textEnum<StrengthLift>().nullable()();

  /// JSON lists of [MuscleGroup] names.
  TextColumn get muscles => text()();
  TextColumn get secondaryMuscles => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// The user's own exercises. Each also has a row in [Exercises], which the
/// logged workouts refer to; a deleted one keeps both, so that old workouts
/// still show its name.
@DataClassName('CustomExerciseRow')
class CustomExercises extends Table with UserTable {
  TextColumn get name => text()();
}

/// Body weight over time, one entry a day. The latest is also the profile's.
@DataClassName('BodyWeightRow')
class BodyWeights extends Table with UserTable {
  /// 'yyyy-MM-dd'.
  TextColumn get date => text().unique()();
  RealColumn get weightKg => real()();
}

@DataClassName('WorkoutRow')
@TableIndex(name: 'workouts_by_date', columns: {#date, #createdAt})
class Workouts extends Table with UserTable {
  TextColumn get name => text()();

  /// 'yyyy-MM-dd', a calendar date and never an instant.
  TextColumn get date => text()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get notes => text()();
  RealColumn get bodyweightKg => real().nullable()();
  IntColumn get age => integer().nullable()();
}

@DataClassName('WorkoutExerciseRow')
@TableIndex(name: 'workout_exercises_by_workout', columns: {#workoutId})
class WorkoutExercises extends Table with UserTable {
  TextColumn get workoutId => text().references(Workouts, #id)();
  TextColumn get exerciseId => text().references(Exercises, #id)();
  IntColumn get position => integer()();
}

@DataClassName('SetRow')
@TableIndex(name: 'sets_by_exercise', columns: {#workoutExerciseId})
class WorkoutSets extends Table with UserTable {
  @override
  String get tableName => 'sets';

  TextColumn get workoutExerciseId =>
      text().references(WorkoutExercises, #id)();
  IntColumn get position => integer()();
  RealColumn get weightKg => real().nullable()();
  IntColumn get reps => integer().nullable()();
  RealColumn get distanceKm => real().nullable()();
  IntColumn get durationSeconds => integer().nullable()();
}

@DataClassName('RecordRow')
class PersonalRecords extends Table with UserTable {
  TextColumn get type => textEnum<RecordType>()();
  RealColumn get value => real()();
  TextColumn get workoutId => text()();

  /// 'yyyy-MM-dd'.
  TextColumn get achievedOn => text()();
  RealColumn get bodyweightKg => real()();
  TextColumn get weightClass => textEnum<WeightClass>()();
  TextColumn get ageGroup => textEnum<AgeGroup>()();
  RealColumn get previousValue => real().nullable()();
  TextColumn get setId => text().nullable()();
  BoolColumn get isEstimate => boolean()();
}

@DataClassName('LedgerRow')
@TableIndex.sql(
  'CREATE UNIQUE INDEX medal_ledger_period '
  'ON medal_ledger (reason, period_key) WHERE period_key IS NOT NULL',
)
class MedalLedger extends Table with UserTable {
  IntColumn get amount => integer()();
  TextColumn get reason => textEnum<MedalReason>()();
  DateTimeColumn get createdAt => dateTime()();

  /// JSON object.
  TextColumn get params => text()();
  TextColumn get periodKey => text().nullable()();
  TextColumn get workoutId => text().nullable()();
}

@DataClassName('OwnedItemRow')
class CharacterItems extends Table with UserTable {
  TextColumn get itemId => text().unique()();
}

@DataClassName('EquippedRow')
class UserCharacterSlots extends Table with UserTable {
  @override
  String get tableName => 'user_character';

  TextColumn get slot => textEnum<CharacterSlot>().unique()();
  TextColumn get itemId => text()();
}

@DataClassName('SnapshotRow')
@TableIndex(name: 'stat_snapshots_by_time', columns: {#computedAt})
class StatSnapshots extends Table with UserTable {
  IntColumn get strength => integer()();
  IntColumn get cardio => integer()();
  IntColumn get endurance => integer()();
  IntColumn get consistency => integer()();
  IntColumn get volume => integer()();
  IntColumn get muscleBalance => integer()();
  IntColumn get overall => integer()();
  DateTimeColumn get computedAt => dateTime()();
  TextColumn get workoutId => text().nullable()();
}

@DriftDatabase(
  tables: [
    Profiles,
    Exercises,
    CustomExercises,
    BodyWeights,
    Workouts,
    WorkoutExercises,
    WorkoutSets,
    PersonalRecords,
    MedalLedger,
    CharacterItems,
    UserCharacterSlots,
    StatSnapshots,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  static QueryExecutor _open() => driftDatabase(
    name: 'horsepower',
    web: DriftWebOptions(
      sqlite3Wasm: Uri.parse('sqlite3.wasm'),
      driftWorker: Uri.parse('drift_worker.js'),
    ),
  );

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(customExercises);
      if (from < 3) {
        await m.createTable(bodyWeights);
        // The only weight known so far is where the chart starts: on the day of
        // the first workout saved with it since any other weight. Without one,
        // the last change of the profile has to do.
        await customStatement('''
INSERT INTO body_weights (id, updated_at, date, weight_kg)
SELECT id, updated_at, date(MIN(updated_at, COALESCE((
  SELECT MIN(created_at) FROM workouts
  WHERE bodyweight_kg = p.weight_kg AND created_at > COALESCE((
    SELECT MAX(created_at) FROM workouts WHERE bodyweight_kg <> p.weight_kg
  ), '')
), updated_at)), 'localtime'), weight_kg
FROM profile p WHERE deleted_at IS NULL LIMIT 1''');
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Seeds a new database and adds catalog entries from app updates.
      await batch(
        (b) => b.insertAllOnConflictUpdate(exercises, [
          for (final e in exerciseCatalog) exerciseRow(e),
        ]),
      );
      await loadCustomExercises();
    },
  );

  static ExerciseRow exerciseRow(Exercise e) => ExerciseRow(
    id: e.id,
    tracking: e.tracking,
    category: e.category,
    lift: e.lift,
    muscles: jsonEncode([for (final m in e.muscles) m.name]),
    secondaryMuscles: jsonEncode([for (final m in e.secondaryMuscles) m.name]),
  );

  /// Hands the user's own exercises to the catalog.
  Future<void> loadCustomExercises() async {
    final rows =
        await (select(
          customExercises,
        )..orderBy([(t) => OrderingTerm(expression: t.name)])).join([
          innerJoin(exercises, exercises.id.equalsExp(customExercises.id)),
        ]).get();
    List<MuscleGroup> muscles(String json) => [
      for (final name in (jsonDecode(json) as List).cast<String>())
        ?MuscleGroup.values.asNameMap()[name],
    ];
    setCustomExercises([
      for (final row in rows)
        if ((row.readTable(customExercises), row.readTable(exercises)) case (
          final own,
          final e,
        ))
          Exercise(
            id: own.id,
            tracking: e.tracking,
            category: e.category,
            muscles: muscles(e.muscles),
            secondaryMuscles: muscles(e.secondaryMuscles),
            bodyweightShare: e.tracking == ExerciseTracking.bodyweight
                ? customBodyweightShare
                : null,
            customName: own.name,
            hidden: own.deletedAt != null,
          ),
    ]);
  }

  /// Hard-deletes all user data; only the catalog stays.
  Future<void> reset() => transaction(() async {
    // Children before parents, for the foreign keys.
    for (final table in <TableInfo<Table, Object?>>[
      workoutSets,
      workoutExercises,
      workouts,
      profiles,
      bodyWeights,
      personalRecords,
      medalLedger,
      characterItems,
      userCharacterSlots,
      statSnapshots,
    ]) {
      await delete(table).go();
    }
    final own = selectOnly(customExercises)..addColumns([customExercises.id]);
    await (delete(exercises)..where((t) => t.id.isInQuery(own))).go();
    await delete(customExercises).go();
    setCustomExercises(const []);
  });
}

/// Tests override this with an in-memory database.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
