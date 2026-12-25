import 'package:horsepower/domain/enums.dart';

enum WorkoutFocus { leg, pull, push, cardio, lowerBody, balanced }

typedef Suggestion = ({
  List<MuscleGroup> missed,
  WorkoutFocus focus,
  List<String> exerciseIds,
});

const Set<MuscleGroup> _upperBodyAndCore = {
  MuscleGroup.chest,
  MuscleGroup.back,
  MuscleGroup.shoulders,
  MuscleGroup.biceps,
  MuscleGroup.triceps,
  MuscleGroup.core,
};

/// What to train next, given the groups trained this week.
Suggestion suggestFocus(Set<MuscleGroup> trained) {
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
  return (
    missed: missed,
    focus: focus,
    exerciseIds: switch (focus) {
      WorkoutFocus.leg => ['squat', 'leg_press', 'deadlift', 'calf_raise'],
      WorkoutFocus.pull => ['pull_up', 'deadlift', 'barbell_row', 'bicep_curl'],
      WorkoutFocus.push => [
        'bench_press',
        'shoulder_press',
        'triceps_pushdown',
      ],
      WorkoutFocus.cardio => ['running'],
      WorkoutFocus.lowerBody => [
        'squat',
        'romanian_deadlift',
        'leg_press',
        'calf_raise',
      ],
      WorkoutFocus.balanced => [],
    },
  );
}
