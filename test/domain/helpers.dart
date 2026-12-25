import 'package:horsepower/domain/workout.dart';

DateTime day(int month, int d, [int year = 2026]) =>
    DateTime.utc(year, month, d);

var _n = 0;

WorkoutSet lift(double kg, [int reps = 5]) =>
    WorkoutSet(id: 's${_n++}', weightKg: kg, reps: reps);

WorkoutSet run(double km, [int seconds = 0]) =>
    WorkoutSet(id: 's${_n++}', distanceKm: km, durationSeconds: seconds);

WorkoutExercise ex(String exerciseId, List<WorkoutSet> sets) =>
    WorkoutExercise(id: 'e${_n++}', exerciseId: exerciseId, sets: sets);

Workout workout(
  String id,
  DateTime date, [
  List<WorkoutExercise> exercises = const [],
]) => Workout(
  id: id,
  name: id,
  date: date,
  createdAt: date,
  exercises: exercises,
);
