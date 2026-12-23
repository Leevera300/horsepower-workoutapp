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
    equipment: [Equipment.barbell],
  ),
  Exercise(
    id: 'incline_db_press',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.push,
    muscles: [MuscleGroup.chest, MuscleGroup.shoulders, MuscleGroup.triceps],
    secondaryMuscles: [MuscleGroup.shoulders, MuscleGroup.triceps],
    equipment: [Equipment.dumbbells],
  ),
  Exercise(
    id: 'overhead_press',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.push,
    muscles: [MuscleGroup.shoulders, MuscleGroup.triceps, MuscleGroup.core],
    secondaryMuscles: [MuscleGroup.triceps, MuscleGroup.core],
    equipment: [Equipment.barbell],
  ),
  Exercise(
    id: 'shoulder_press',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.push,
    muscles: [MuscleGroup.shoulders, MuscleGroup.triceps],
    secondaryMuscles: [MuscleGroup.triceps],
    equipment: [
      Equipment.dumbbells,
      Equipment.machines,
      Equipment.barbell,
      Equipment.kettlebells,
    ],
  ),
  Exercise(
    id: 'triceps_pushdown',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.push,
    muscles: [MuscleGroup.triceps],
    equipment: [Equipment.machines, Equipment.bands],
  ),
  Exercise(
    id: 'pull_up',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.back, MuscleGroup.biceps],
    secondaryMuscles: [MuscleGroup.biceps],
    bodyweightShare: 1,
    equipment: [Equipment.pullUpBar],
  ),
  Exercise(
    id: 'lat_pulldown',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.back, MuscleGroup.biceps],
    secondaryMuscles: [MuscleGroup.biceps],
    equipment: [Equipment.machines, Equipment.bands],
  ),
  Exercise(
    id: 'barbell_row',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.back, MuscleGroup.biceps],
    secondaryMuscles: [MuscleGroup.biceps],
    equipment: [Equipment.barbell],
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
    equipment: [Equipment.barbell],
  ),
  Exercise(
    id: 'bicep_curl',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.biceps],
    equipment: [
      Equipment.dumbbells,
      Equipment.barbell,
      Equipment.bands,
      Equipment.kettlebells,
    ],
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
    bodyweightShare: 0.7,
  ),
  Exercise(
    id: 'leg_press',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.quads, MuscleGroup.glutes],
    secondaryMuscles: [MuscleGroup.glutes],
    equipment: [Equipment.machines],
  ),
  Exercise(
    id: 'romanian_deadlift',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.hamstrings, MuscleGroup.glutes, MuscleGroup.back],
    secondaryMuscles: [MuscleGroup.back],
    equipment: [Equipment.barbell, Equipment.dumbbells, Equipment.kettlebells],
  ),
  Exercise(
    id: 'calf_raise',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.calves],
    bodyweightShare: 1,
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
    equipment: [Equipment.machines],
  ),
  Exercise(
    id: 'push_up',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.push,
    muscles: [
      MuscleGroup.chest,
      MuscleGroup.triceps,
      MuscleGroup.shoulders,
      MuscleGroup.core,
    ],
    secondaryMuscles: [
      MuscleGroup.triceps,
      MuscleGroup.shoulders,
      MuscleGroup.core,
    ],
    bodyweightShare: 0.64,
  ),
  Exercise(
    id: 'pike_push_up',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.push,
    muscles: [MuscleGroup.shoulders, MuscleGroup.triceps],
    secondaryMuscles: [MuscleGroup.triceps],
    bodyweightShare: 0.6,
  ),
  Exercise(
    id: 'dip',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.push,
    muscles: [MuscleGroup.chest, MuscleGroup.triceps, MuscleGroup.shoulders],
    secondaryMuscles: [MuscleGroup.shoulders],
    bodyweightShare: 0.95,
    equipment: [Equipment.machines],
  ),
  Exercise(
    id: 'db_bench_press',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.push,
    muscles: [MuscleGroup.chest, MuscleGroup.triceps, MuscleGroup.shoulders],
    secondaryMuscles: [MuscleGroup.triceps, MuscleGroup.shoulders],
    equipment: [Equipment.dumbbells],
  ),
  Exercise(
    id: 'chest_fly',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.push,
    muscles: [MuscleGroup.chest, MuscleGroup.shoulders],
    secondaryMuscles: [MuscleGroup.shoulders],
    equipment: [Equipment.dumbbells, Equipment.machines, Equipment.bands],
  ),
  Exercise(
    id: 'lateral_raise',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.push,
    muscles: [MuscleGroup.shoulders],
    equipment: [Equipment.dumbbells, Equipment.bands, Equipment.machines],
  ),
  Exercise(
    id: 'chin_up',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.back, MuscleGroup.biceps],
    bodyweightShare: 1,
    equipment: [Equipment.pullUpBar],
  ),
  Exercise(
    id: 'db_row',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.back, MuscleGroup.biceps],
    secondaryMuscles: [MuscleGroup.biceps],
    equipment: [Equipment.dumbbells, Equipment.kettlebells],
  ),
  Exercise(
    id: 'seated_row',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.back, MuscleGroup.biceps],
    secondaryMuscles: [MuscleGroup.biceps],
    equipment: [Equipment.machines, Equipment.bands],
  ),
  Exercise(
    id: 'face_pull',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.shoulders, MuscleGroup.back],
    secondaryMuscles: [MuscleGroup.back],
    equipment: [Equipment.machines, Equipment.bands],
  ),
  Exercise(
    id: 'hammer_curl',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.biceps],
    equipment: [Equipment.dumbbells],
  ),
  Exercise(
    id: 'superman',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.pull,
    muscles: [MuscleGroup.back, MuscleGroup.glutes],
    secondaryMuscles: [MuscleGroup.glutes],
    bodyweightShare: 0.3,
  ),
  Exercise(
    id: 'goblet_squat',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.quads, MuscleGroup.glutes, MuscleGroup.core],
    secondaryMuscles: [MuscleGroup.core],
    equipment: [Equipment.dumbbells, Equipment.kettlebells],
  ),
  Exercise(
    id: 'lunge',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.quads, MuscleGroup.glutes, MuscleGroup.hamstrings],
    secondaryMuscles: [MuscleGroup.hamstrings],
    bodyweightShare: 0.7,
  ),
  Exercise(
    id: 'bulgarian_split_squat',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.quads, MuscleGroup.glutes, MuscleGroup.hamstrings],
    secondaryMuscles: [MuscleGroup.hamstrings],
    bodyweightShare: 0.75,
  ),
  Exercise(
    id: 'step_up',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.quads, MuscleGroup.glutes],
    secondaryMuscles: [MuscleGroup.glutes],
    bodyweightShare: 0.8,
  ),
  Exercise(
    id: 'leg_extension',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.quads],
    equipment: [Equipment.machines],
  ),
  Exercise(
    id: 'leg_curl',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.hamstrings],
    equipment: [Equipment.machines, Equipment.bands],
  ),
  Exercise(
    id: 'hip_thrust',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.glutes, MuscleGroup.hamstrings],
    secondaryMuscles: [MuscleGroup.hamstrings],
    bodyweightShare: 0.6,
    equipment: [Equipment.barbell, Equipment.dumbbells, Equipment.machines],
  ),
  Exercise(
    id: 'glute_bridge',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [MuscleGroup.glutes, MuscleGroup.hamstrings],
    secondaryMuscles: [MuscleGroup.hamstrings],
    bodyweightShare: 0.6,
  ),
  Exercise(
    id: 'kettlebell_swing',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.legs,
    muscles: [
      MuscleGroup.glutes,
      MuscleGroup.hamstrings,
      MuscleGroup.back,
      MuscleGroup.core,
    ],
    secondaryMuscles: [MuscleGroup.back, MuscleGroup.core],
    equipment: [Equipment.kettlebells],
  ),
  Exercise(
    id: 'side_plank',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.core,
    muscles: [MuscleGroup.core],
  ),
  Exercise(
    id: 'sit_up',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.core,
    muscles: [MuscleGroup.core],
    bodyweightShare: 0.35,
  ),
  Exercise(
    id: 'crunch',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.core,
    muscles: [MuscleGroup.core],
    bodyweightShare: 0.2,
  ),
  Exercise(
    id: 'leg_raise',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.core,
    muscles: [MuscleGroup.core],
    bodyweightShare: 0.35,
  ),
  Exercise(
    id: 'russian_twist',
    tracking: ExerciseTracking.weightReps,
    category: ExerciseCategory.core,
    muscles: [MuscleGroup.core],
    bodyweightShare: 0.25,
  ),
  Exercise(
    id: 'bird_dog',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.core,
    muscles: [MuscleGroup.core, MuscleGroup.back, MuscleGroup.glutes],
    secondaryMuscles: [MuscleGroup.back, MuscleGroup.glutes],
    bodyweightShare: 0.2,
  ),
  Exercise(
    id: 'burpee',
    tracking: ExerciseTracking.bodyweight,
    category: ExerciseCategory.cardio,
    muscles: [
      MuscleGroup.cardio,
      MuscleGroup.quads,
      MuscleGroup.chest,
      MuscleGroup.core,
    ],
    secondaryMuscles: [MuscleGroup.quads, MuscleGroup.chest, MuscleGroup.core],
    bodyweightShare: 0.7,
  ),
  Exercise(
    id: 'walking',
    tracking: ExerciseTracking.distanceTime,
    category: ExerciseCategory.cardio,
    muscles: [MuscleGroup.cardio, MuscleGroup.quads, MuscleGroup.calves],
    secondaryMuscles: [MuscleGroup.quads, MuscleGroup.calves],
  ),
  Exercise(
    id: 'jump_rope',
    tracking: ExerciseTracking.distanceTime,
    category: ExerciseCategory.cardio,
    muscles: [MuscleGroup.cardio, MuscleGroup.calves],
    secondaryMuscles: [MuscleGroup.calves],
  ),
  Exercise(
    id: 'rowing_machine',
    tracking: ExerciseTracking.distanceTime,
    category: ExerciseCategory.cardio,
    muscles: [MuscleGroup.cardio, MuscleGroup.back, MuscleGroup.quads],
    secondaryMuscles: [MuscleGroup.back, MuscleGroup.quads],
    equipment: [Equipment.machines],
  ),
  Exercise(
    id: 'elliptical',
    tracking: ExerciseTracking.distanceTime,
    category: ExerciseCategory.cardio,
    muscles: [MuscleGroup.cardio, MuscleGroup.quads, MuscleGroup.glutes],
    secondaryMuscles: [MuscleGroup.quads, MuscleGroup.glutes],
    equipment: [Equipment.machines],
  ),
  Exercise(
    id: 'swimming',
    tracking: ExerciseTracking.distanceTime,
    category: ExerciseCategory.cardio,
    muscles: [MuscleGroup.cardio, MuscleGroup.back, MuscleGroup.shoulders],
    secondaryMuscles: [MuscleGroup.back, MuscleGroup.shoulders],
    equipment: [Equipment.fullGym],
  ),
];

final Map<String, Exercise> _byId = {for (final e in exerciseCatalog) e.id: e};

/// A middle value for the user's own bodyweight exercises, whose movement is
/// unknown.
const customBodyweightShare = 0.5;

/// The user's own exercises by id, as loaded from the database.
final Map<String, Exercise> _custom = {};

Iterable<Exercise> get ownExercises => _custom.values;

/// Replaces the user's own exercises. Called by the database only, whenever it
/// opens or they change.
void setCustomExercises(Iterable<Exercise> exercises) {
  _custom
    ..clear()
    ..addEntries(exercises.map((e) => MapEntry(e.id, e)));
}

Exercise? exerciseById(String id) => _byId[id] ?? _custom[id];

/// A plank is held, not repeated.
bool isTimedHold(String exerciseId) =>
    exerciseId == 'plank' || exerciseId == 'side_plank';

/// All muscle groups the exercises work; unknown ids are ignored.
Set<MuscleGroup> detectMuscles(Iterable<WorkoutExercise> exercises) => {
  for (final e in exercises) ...?exerciseById(e.exerciseId)?.muscles,
};
