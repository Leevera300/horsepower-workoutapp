import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/muscle_sets.dart';
import 'package:horsepower/domain/workout.dart';

Workout _workout(List<(String, int)> exercises) => Workout(
  id: 'w',
  name: '',
  date: DateTime.utc(2026, 12, 3),
  createdAt: DateTime.utc(2026, 12, 3),
  exercises: [
    for (final (id, sets) in exercises)
      WorkoutExercise(
        id: id,
        exerciseId: id,
        sets: [for (var i = 0; i < sets; i++) WorkoutSet(id: '$id$i')],
      ),
  ],
);

void main() {
  test('every group, all zero without workouts', () {
    final counts = muscleSetCounts(const []);
    expect(counts.keys, MuscleGroup.values);
    expect(counts.values.toSet(), {(primary: 0, assisted: 0)});
  });

  test('primary and assisted sets add up over workouts', () {
    final counts = muscleSetCounts([
      _workout([('bench_press', 3), ('triceps_pushdown', 2)]),
      _workout([('bench_press', 1)]),
    ]);
    expect(counts[MuscleGroup.chest], (primary: 4, assisted: 0));
    expect(counts[MuscleGroup.triceps], (primary: 2, assisted: 4));
    expect(counts[MuscleGroup.shoulders], (primary: 0, assisted: 4));
  });

  test('cardio counts sessions; unknown and empty exercises count nothing', () {
    final counts = muscleSetCounts([
      _workout([('running', 2), ('cycling', 1)]),
      _workout([('running', 1)]),
      _workout([('nope', 3), ('squat', 0)]),
    ]);
    expect(counts[MuscleGroup.cardio], (primary: 2, assisted: 0));
    expect(counts[MuscleGroup.quads], (primary: 0, assisted: 4));
  });
}
