import 'package:horsepower/domain/date_only.dart';
import 'package:horsepower/domain/workout.dart';

/// Every set of [workouts] as one CSV row, oldest first. Always in kg and km,
/// with English column names, so that the file means the same everywhere.
String workoutsCsv(
  List<Workout> workouts,
  String Function(String exerciseId) exerciseName,
) {
  const date = DateOnlyConverter();
  final ordered = [...workouts]..sort((a, b) => a.date.compareTo(b.date));
  final rows = <List<Object?>>[
    [
      'date',
      'workout',
      'exercise',
      'set',
      'weight_kg',
      'reps',
      'distance_km',
      'seconds',
      'notes',
    ],
    for (final w in ordered)
      for (final e in w.exercises)
        for (final (i, s) in e.sets.indexed)
          [
            date.toJson(w.date),
            w.name,
            exerciseName(e.exerciseId),
            i + 1,
            _number(s.weightKg),
            s.reps,
            _number(s.distanceKm),
            s.durationSeconds,
            w.notes,
          ],
  ];
  return rows.map((r) => r.map(_cell).join(',')).join('\r\n');
}

/// Without the noise that converting from pounds and miles leaves.
num? _number(double? v) => v == null ? null : (v * 1000).round() / 1000;

String _cell(Object? value) {
  final s = '${value ?? ''}';
  return s.contains(RegExp('[",\r\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
}
