import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/exercise.dart';
import 'package:uuid/uuid.dart';

/// The user's own exercises. After each change they are in the catalog, where
/// `exerciseById` finds them.
class CustomExerciseRepository {
  CustomExerciseRepository(this._db);

  final AppDatabase _db;

  /// Returns the new exercise's id.
  Future<String> add({
    required String name,
    required MuscleGroup muscle,
    required ExerciseTracking tracking,
  }) async {
    final id = 'custom_${const Uuid().v4()}';
    await _db.transaction(() async {
      await _db
          .into(_db.exercises)
          .insert(
            AppDatabase.exerciseRow(
              Exercise(
                id: id,
                tracking: tracking,
                category: categoryOf(muscle),
                muscles: [muscle],
              ),
            ),
          );
      await _db
          .into(_db.customExercises)
          .insert(
            CustomExercisesCompanion.insert(
              id: id,
              name: name,
              updatedAt: DateTime.now().toUtc(),
            ),
          );
    });
    await _db.loadCustomExercises();
    return id;
  }

  /// Takes it out of the picker; workouts that used it keep it.
  Future<void> remove(String id) async {
    final now = DateTime.now().toUtc();
    await (_db.update(
      _db.customExercises,
    )..where((t) => t.id.equals(id))).write(
      CustomExercisesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
    await _db.loadCustomExercises();
  }

  static ExerciseCategory categoryOf(MuscleGroup muscle) => switch (muscle) {
    MuscleGroup.chest ||
    MuscleGroup.shoulders ||
    MuscleGroup.triceps => ExerciseCategory.push,
    MuscleGroup.back || MuscleGroup.biceps => ExerciseCategory.pull,
    MuscleGroup.quads ||
    MuscleGroup.hamstrings ||
    MuscleGroup.glutes ||
    MuscleGroup.calves => ExerciseCategory.legs,
    MuscleGroup.core => ExerciseCategory.core,
    MuscleGroup.cardio => ExerciseCategory.cardio,
  };
}

final customExerciseRepositoryProvider = Provider<CustomExerciseRepository>(
  (ref) => CustomExerciseRepository(ref.watch(databaseProvider)),
);
