import 'package:flutter/widgets.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/log/input_limits.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:uuid/uuid.dart';

/// What the form holds while it is being typed.
enum InputError {
  weight,
  reps,
  seconds,
  time,
  distance,
  duration,
  pace,
  emptyExercise,
}

const _uuid = Uuid();

/// A plank is held, not repeated.
bool isTimedHold(String exerciseId) => exerciseId == 'plank';

class SetDraft {
  SetDraft([WorkoutSet? s, String exerciseId = ''])
    : id = s?.id ?? _uuid.v4(),
      weight = TextEditingController(
        text: s?.weightKg == null ? '' : inputNumber(s!.weightKg!),
      ),
      reps = TextEditingController(
        text:
            '${(isTimedHold(exerciseId) ? s?.durationSeconds : s?.reps) ?? ''}',
      ),
      distance = TextEditingController(
        text: s?.distanceKm == null ? '' : inputNumber(s!.distanceKm!),
      ),
      time = TextEditingController(
        text: s?.durationSeconds == null
            ? ''
            : formatDuration(s!.durationSeconds!),
      );

  /// A new set with the same values as [other].
  factory SetDraft.copy(SetDraft other) => SetDraft()
    ..weight.text = other.weight.text
    ..reps.text = other.reps.text
    ..distance.text = other.distance.text
    ..time.text = other.time.text;

  final String id;
  final TextEditingController weight;

  /// Reps, or seconds for a timed hold.
  final TextEditingController reps;
  final TextEditingController distance;
  final TextEditingController time;

  /// Unticked sets are not saved.
  bool done = true;

  List<TextEditingController> get _fields => [weight, reps, distance, time];
  bool get isEmpty => _fields.every((c) => c.text.trim().isEmpty);
  String get signature => '${_fields.map((c) => c.text).join('|')}|$done';

  void dispose() {
    for (final c in _fields) {
      c.dispose();
    }
  }
}

class ExerciseDraft {
  ExerciseDraft(this.exerciseId, {String? id, List<SetDraft>? sets})
    : id = id ?? _uuid.v4(),
      sets = sets ?? [SetDraft()];

  final String id;
  final String exerciseId;
  final List<SetDraft> sets;

  ExerciseTracking get tracking =>
      exerciseById(exerciseId)?.tracking ?? ExerciseTracking.weightReps;
}

typedef DraftResult = ({
  List<WorkoutExercise> exercises,
  Map<Object, InputError> errors,
  InputError? runDistance,
  InputError? runTime,
});

class WorkoutDraft {
  WorkoutDraft([Workout? w]) : date = w?.date {
    if (w == null) return;
    name.text = w.name;
    notes.text = w.notes;
    var km = 0.0;
    var seconds = 0;
    for (final e in w.exercises) {
      if (e.exerciseId == 'running') {
        _runId ??= e.id;
        _runSetId ??= e.sets.firstOrNull?.id;
        for (final s in e.sets) {
          km += s.distanceKm ?? 0;
          seconds += s.durationSeconds ?? 0;
        }
      } else {
        exercises.add(
          ExerciseDraft(
            e.exerciseId,
            id: e.id,
            sets: [for (final s in e.sets) SetDraft(s, e.exerciseId)],
          ),
        );
      }
    }
    if (km > 0) runDistance.text = inputNumber(km);
    if (seconds >= 3600) runHours.text = '${seconds ~/ 3600}';
    if (seconds > 0) {
      runMinutes.text = '${seconds ~/ 60 % 60}';
      runSeconds.text = '${seconds % 60}';
    }
  }

  final name = TextEditingController();
  final notes = TextEditingController();
  final runDistance = TextEditingController();
  final runHours = TextEditingController();
  final runMinutes = TextEditingController();
  final runSeconds = TextEditingController();
  final exercises = <ExerciseDraft>[];

  /// Null means today.
  DateTime? date;
  String? _runId;
  String? _runSetId;
  final _removed = <SetDraft>[];

  List<TextEditingController> get _runFields => [
    runDistance,
    runHours,
    runMinutes,
    runSeconds,
  ];

  bool get hasStrengthInput => exercises.isNotEmpty;
  bool get hasRunInput => _runFields.any((c) => c.text.trim().isNotEmpty);

  /// Changes with any input.
  String get signature => [
    name.text,
    notes.text,
    date,
    for (final c in _runFields) c.text,
    for (final e in exercises) ...[
      e.exerciseId,
      for (final s in e.sets) s.signature,
    ],
  ].join('\n');

  /// Seconds typed on the Running tab; null while invalid or empty.
  int? get runDuration {
    int? part(TextEditingController c) =>
        c.text.trim().isEmpty ? 0 : int.tryParse(c.text.trim());
    final parts = [part(runHours), part(runMinutes), part(runSeconds)];
    if (parts.any((v) => v == null || v < 0)) return null;
    final [h, m, s] = parts.cast<int>();
    if (m > 59 || s > 59) return null;
    final total = h * 3600 + m * 60 + s;
    return total > 0 ? total : null;
  }

  double? get runKm {
    final km = parseDecimal(runDistance.text);
    return km != null && km > 0 ? km : null;
  }

  void removeSet(ExerciseDraft e, SetDraft s) {
    e.sets.remove(s);
    _removed.add(s);
  }

  void removeExercise(ExerciseDraft e) {
    exercises.remove(e);
    _removed.addAll(e.sets);
  }

  /// The valid part of the input, and what is wrong with the rest.
  DraftResult read() {
    final errors = <Object, InputError>{};
    final result = <WorkoutExercise>[];
    for (final e in exercises) {
      final sets = <WorkoutSet>[];
      var failed = false;
      for (final s in e.sets) {
        if (!s.done || s.isEmpty) continue;
        final (set, error) = _readSet(e, s);
        if (error != null) {
          errors[s] = error;
          failed = true;
        } else {
          sets.add(set!);
        }
      }
      if (sets.isNotEmpty) {
        result.add(
          WorkoutExercise(id: e.id, exerciseId: e.exerciseId, sets: sets),
        );
      } else if (!failed && (e.sets.isEmpty || e.sets.any((s) => s.done))) {
        errors[e] = InputError.emptyExercise;
      }
    }
    InputError? distanceError;
    InputError? timeError;
    if (hasRunInput) {
      var km = runKm;
      var seconds = runDuration;
      if (km != null && km > maxDistanceKm) km = null;
      if (seconds != null && seconds > maxDurationHours * 3600) seconds = null;
      if (km == null) distanceError = InputError.distance;
      if (seconds == null) timeError = InputError.duration;
      if (km != null &&
          seconds != null &&
          seconds < km * minRunPaceSecondsPerKm) {
        timeError = InputError.pace;
      }
      if (km != null && seconds != null && timeError == null) {
        result.add(
          WorkoutExercise(
            id: _runId ??= _uuid.v4(),
            exerciseId: 'running',
            sets: [
              WorkoutSet(
                id: _runSetId ??= _uuid.v4(),
                distanceKm: km,
                durationSeconds: seconds,
              ),
            ],
          ),
        );
      }
    }
    return (
      exercises: result,
      errors: errors,
      runDistance: distanceError,
      runTime: timeError,
    );
  }

  (WorkoutSet?, InputError?) _readSet(ExerciseDraft e, SetDraft s) {
    int? count(int max) {
      final n = int.tryParse(s.reps.text.trim());
      return n != null && n > 0 && n <= max ? n : null;
    }

    switch (e.tracking) {
      case ExerciseTracking.weightReps:
        final kg = parseDecimal(s.weight.text);
        if (kg == null || kg > maxWeightKg) return (null, InputError.weight);
        final reps = count(maxReps);
        if (reps == null) return (null, InputError.reps);
        return (WorkoutSet(id: s.id, weightKg: kg, reps: reps), null);
      case ExerciseTracking.bodyweight:
        final hold = isTimedHold(e.exerciseId);
        final n = count(hold ? maxHoldHours * 3600 : maxReps);
        if (hold) {
          return n == null
              ? (null, InputError.seconds)
              : (WorkoutSet(id: s.id, durationSeconds: n), null);
        }
        return n == null
            ? (null, InputError.reps)
            : (WorkoutSet(id: s.id, reps: n), null);
      case ExerciseTracking.distanceTime:
        final seconds = parseDuration(s.time.text);
        if (seconds == null ||
            seconds == 0 ||
            seconds > maxDurationHours * 3600) {
          return (null, InputError.time);
        }
        final km = s.distance.text.trim().isEmpty
            ? null
            : parseDecimal(s.distance.text);
        if (s.distance.text.trim().isNotEmpty &&
            (km == null || km == 0 || km > maxDistanceKm)) {
          return (null, InputError.distance);
        }
        return (
          WorkoutSet(id: s.id, distanceKm: km, durationSeconds: seconds),
          null,
        );
    }
  }

  void dispose() {
    for (final c in [name, notes, ..._runFields]) {
      c.dispose();
    }
    for (final s in [..._removed, for (final e in exercises) ...e.sets]) {
      s.dispose();
    }
  }
}
