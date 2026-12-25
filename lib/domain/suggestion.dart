import 'dart:math' as math;

import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/exercise.dart';

enum WorkoutFocus { leg, pull, push, cardio, lowerBody, balanced }

typedef Suggestion = ({
  List<MuscleGroup> missed,
  WorkoutFocus focus,
  List<String> exerciseIds,
  ({int sets, int reps}) sets,
});

const Set<MuscleGroup> _upperBodyAndCore = {
  MuscleGroup.chest,
  MuscleGroup.back,
  MuscleGroup.shoulders,
  MuscleGroup.biceps,
  MuscleGroup.triceps,
  MuscleGroup.core,
};

/// Best first. The first ones that fit the profile are suggested.
const Map<WorkoutFocus, List<String>> _candidates = {
  WorkoutFocus.leg: [
    'squat',
    'leg_press',
    'deadlift',
    'calf_raise',
    'goblet_squat',
    'lunge',
    'glute_bridge',
    'step_up',
  ],
  WorkoutFocus.pull: [
    'pull_up',
    'deadlift',
    'barbell_row',
    'bicep_curl',
    'lat_pulldown',
    'seated_row',
    'db_row',
    'face_pull',
    'hammer_curl',
    'superman',
    'bird_dog',
    'plank',
  ],
  WorkoutFocus.push: [
    'bench_press',
    'shoulder_press',
    'triceps_pushdown',
    'push_up',
    'db_bench_press',
    'lateral_raise',
    'pike_push_up',
    'plank',
  ],
  WorkoutFocus.cardio: ['running'],
  WorkoutFocus.lowerBody: [
    'squat',
    'romanian_deadlift',
    'leg_press',
    'calf_raise',
    'goblet_squat',
    'lunge',
    'glute_bridge',
    'step_up',
  ],
  WorkoutFocus.balanced: [],
};

/// Better learned with someone watching, or too heavy to start with.
const notForBeginners = {
  'deadlift',
  'romanian_deadlift',
  'barbell_row',
  'pull_up',
  'pike_push_up',
};

/// Whether someone with [owned] equipment can do [exercise]. No equipment
/// named at all means that the user did not say, so nothing is ruled out.
bool canDo(Exercise exercise, List<Equipment> owned) =>
    exercise.equipment.isEmpty ||
    owned.isEmpty ||
    owned.contains(Equipment.fullGym) ||
    exercise.equipment.any(owned.contains);

/// Sets and repetitions that suit the goal.
({int sets, int reps}) setsFor(
  TrainingGoal goal,
  TrainingExperience experience,
) {
  final (sets, reps) = switch (goal) {
    TrainingGoal.strength => (4, 5),
    TrainingGoal.muscle => (4, 10),
    TrainingGoal.endurance => (3, 15),
    TrainingGoal.weightLoss => (3, 12),
    TrainingGoal.health => (3, 10),
  };
  return experience == TrainingExperience.beginner
      // Fewer, lighter sets while the movements are new.
      ? (sets: 3, reps: math.max(reps, 8))
      : (sets: sets, reps: reps);
}

/// What to train next, given the groups trained this week and the profile.
/// Exercises in [ruledOut] are never suggested.
Suggestion suggestFocus(
  Set<MuscleGroup> trained, {
  List<Equipment> equipment = const [],
  TrainingExperience experience = TrainingExperience.intermediate,
  TrainingGoal goal = TrainingGoal.health,
  Set<String> ruledOut = const {},
}) {
  final missed = [
    for (final m in MuscleGroup.values)
      if (!trained.contains(m)) m,
  ];
  final WorkoutFocus focus;
  if (trained.isNotEmpty && _upperBodyAndCore.containsAll(trained)) {
    focus = WorkoutFocus.lowerBody;
  } else if (missed.contains(MuscleGroup.quads) ||
      missed.contains(MuscleGroup.hamstrings) ||
      missed.contains(MuscleGroup.glutes)) {
    focus = WorkoutFocus.leg;
  } else if (missed.contains(MuscleGroup.back)) {
    focus = WorkoutFocus.pull;
  } else if (missed.contains(MuscleGroup.chest)) {
    focus = WorkoutFocus.push;
  } else if (missed.contains(MuscleGroup.cardio)) {
    focus = WorkoutFocus.cardio;
  } else {
    focus = WorkoutFocus.balanced;
  }
  final beginner = experience == TrainingExperience.beginner;
  final fitting = [
    for (final id in _candidates[focus]!)
      if (!ruledOut.contains(id) &&
          canDo(exerciseById(id)!, equipment) &&
          !(beginner && notForBeginners.contains(id)))
        id,
  ].take(beginner ? 3 : 4);
  final cardio = beginner ? 'walking' : 'running';
  final cardioGoal =
      goal == TrainingGoal.endurance || goal == TrainingGoal.weightLoss;
  return (
    missed: missed,
    focus: focus,
    exerciseIds: [
      ...fitting,
      if (cardioGoal &&
          focus != WorkoutFocus.cardio &&
          focus != WorkoutFocus.balanced &&
          !ruledOut.contains(cardio))
        cardio,
    ],
    sets: setsFor(goal, experience),
  );
}
