// Every entry spells out its category, including the default one.
// ignore_for_file: avoid_redundant_argument_values

import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/exercise.dart';
import 'package:horsepower/domain/workout.dart';

const exerciseCatalog = <Exercise>[
  Exercise(
    id: 'bench_press',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.push,
    lift: StrengthLift.bench,
    muscles: [MuscleGroup.chest, MuscleGroup.triceps, MuscleGroup.shoulders],
    secondaryMuscles: [MuscleGroup.triceps, MuscleGroup.shoulders],
  ),
  Exercise(
    id: 'incline_db_press',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.push,
    muscles: [MuscleGroup.chest, MuscleGroup.shoulders, MuscleGroup.triceps],
    secondaryMuscles: [MuscleGroup.shoulders, MuscleGroup.triceps],
  ),
  Exercise(
    id: 'overhead_press',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.push,
    muscles: [MuscleGroup.shoulders, MuscleGroup.triceps, MuscleGroup.core],
    secondaryMuscles: [MuscleGroup.triceps, MuscleGroup.core],
  ),
  Exercise(
    id: 'shoulder_press',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.push,
    muscles: [MuscleGroup.shoulders, MuscleGroup.triceps],
    secondaryMuscles: [MuscleGroup.triceps],
  ),
  Exercise(
    id: 'triceps_pushdown',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.push,
    muscles: [MuscleGroup.triceps],
  ),
  Exercise(
    id: 'pull_up',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.back, MuscleGroup.biceps],
    secondaryMuscles: [MuscleGroup.biceps],
  ),
  Exercise(
    id: 'lat_pulldown',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.back, MuscleGroup.biceps],
    secondaryMuscles: [MuscleGroup.biceps],
  ),
  Exercise(
    id: 'barbell_row',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.back, MuscleGroup.biceps],
    secondaryMuscles: [MuscleGroup.biceps],
  ),
  Exercise(
    id: 'deadlift',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.pull,
    lift: StrengthLift.deadlift,
    muscles: [
      MuscleGroup.hamstrings,
      MuscleGroup.glutes,
      MuscleGroup.back,
      MuscleGroup.core,
    ],
    secondaryMuscles: [MuscleGroup.core],
  ),
  Exercise(
    id: 'bicep_curl',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.biceps],
  ),
  Exercise(
    id: 'squat',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    lift: StrengthLift.squat,
    muscles: [
      MuscleGroup.quads,
      MuscleGroup.glutes,
      MuscleGroup.hamstrings,
      MuscleGroup.core,
    ],
    secondaryMuscles: [MuscleGroup.hamstrings, MuscleGroup.core],
  ),
  Exercise(
    id: 'leg_press',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.quads, MuscleGroup.glutes],
    secondaryMuscles: [MuscleGroup.glutes],
  ),
  Exercise(
    id: 'romanian_deadlift',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.hamstrings, MuscleGroup.glutes, MuscleGroup.back],
    secondaryMuscles: [MuscleGroup.back],
  ),
  Exercise(
    id: 'calf_raise',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.calves],
  ),
  Exercise(
    id: 'plank',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.core,
    muscles: [MuscleGroup.core],
  ),
  Exercise(
    id: 'running',
    tracking: ExerciseTracking.distanceTime,
    category: ExerciseCategory.cardio,
    muscles: [
      MuscleGroup.cardio,
      MuscleGroup.quads,
      MuscleGroup.hamstrings,
      MuscleGroup.calves,
    ],
    secondaryMuscles: [
      MuscleGroup.quads,
      MuscleGroup.hamstrings,
      MuscleGroup.calves,
    ],
  ),
  Exercise(
    id: 'cycling',
    tracking: ExerciseTracking.distanceTime,
    category: ExerciseCategory.cardio,
    muscles: [
      MuscleGroup.cardio,
      MuscleGroup.quads,
      MuscleGroup.hamstrings,
      MuscleGroup.calves,
    ],
    secondaryMuscles: [
      MuscleGroup.quads,
      MuscleGroup.hamstrings,
      MuscleGroup.calves,
    ],
  ),
];

final Map<String, Exercise> _byId = {for (final e in exerciseCatalog) e.id: e};

Exercise? exerciseById(String id) => _byId[id];

/// All muscle groups the exercises work; unknown ids are ignored.
Set<MuscleGroup> detectMuscles(Iterable<WorkoutExercise> exercises) => {
  for (final e in exercises) ...?exerciseById(e.exerciseId)?.muscles,
};
