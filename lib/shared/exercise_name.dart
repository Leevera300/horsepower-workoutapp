import 'package:horsepower/l10n/app_localizations.dart';

/// Translated catalog exercise name; an unknown id is returned as is.
String exerciseName(AppLocalizations l, String id) => switch (id) {
  'bench_press' => l.exercise_bench_press,
  'incline_db_press' => l.exercise_incline_db_press,
  'overhead_press' => l.exercise_overhead_press,
  'shoulder_press' => l.exercise_shoulder_press,
  'triceps_pushdown' => l.exercise_triceps_pushdown,
  'pull_up' => l.exercise_pull_up,
  'lat_pulldown' => l.exercise_lat_pulldown,
  'barbell_row' => l.exercise_barbell_row,
  'deadlift' => l.exercise_deadlift,
  'bicep_curl' => l.exercise_bicep_curl,
  'squat' => l.exercise_squat,
  'leg_press' => l.exercise_leg_press,
  'romanian_deadlift' => l.exercise_romanian_deadlift,
  'calf_raise' => l.exercise_calf_raise,
  'plank' => l.exercise_plank,
  'running' => l.exercise_running,
  'cycling' => l.exercise_cycling,
  _ => id,
};
