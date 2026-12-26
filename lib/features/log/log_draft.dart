import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/date_only.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/log/input_limits.dart';
import 'package:horsepower/shared/units.dart';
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

class SetDraft {
  SetDraft([WorkoutSet? s, String exerciseId = '', Units units = Units.metric])
    : id = s?.id ?? _uuid.v4(),
      weight = TextEditingController(
        text: s?.weightKg == null ? '' : inputNumber(s!.weightKg! / units.kg),
      ),
      reps = TextEditingController(
        text:
            '${(isTimedHold(exerciseId) ? s?.durationSeconds : s?.reps) ?? ''}',
      ),
      distance = TextEditingController(
        text: s?.distanceKm == null
            ? ''
            : inputNumber(s!.distanceKm! / units.km),
      ),
      time = TextEditingController(
        text: s?.durationSeconds == null
            ? ''
            : formatDuration(s!.durationSeconds!),
      ) {
    // Converting to pounds and back would shift the value a little.
    if (s?.weightKg case final kg?) _exactKg = (weight.text, kg);
    if (s?.distanceKm case final km?) _exactKm = (distance.text, km);
  }

  /// A new set with the same values as [other].
  factory SetDraft.copy(SetDraft other) => SetDraft()
    ..weight.text = other.weight.text
    ..reps.text = other.reps.text
    ..distance.text = other.distance.text
    ..time.text = other.time.text
    .._exactKg = other._exactKg
    .._exactKm = other._exactKm;

  /// From [_toJson].
  SetDraft._saved(Map<String, dynamic> json)
    : id = json['id'] as String,
      weight = TextEditingController(text: json['weight'] as String),
      reps = TextEditingController(text: json['reps'] as String),
      distance = TextEditingController(text: json['distance'] as String),
      time = TextEditingController(text: json['time'] as String),
      done = json['done'] as bool {
    if (json['kg'] case final num kg) _exactKg = (weight.text, kg.toDouble());
    if (json['km'] case final num km) _exactKm = (distance.text, km.toDouble());
  }

  final String id;
  final TextEditingController weight;

  /// Reps, or seconds for a timed hold.
  final TextEditingController reps;
  final TextEditingController distance;
  final TextEditingController time;

  (String, double)? _exactKg;
  (String, double)? _exactKm;

  static double? _exact(
    TextEditingController c,
    (String, double)? exact,
    double unit,
  ) {
    if (exact != null && exact.$1 == c.text) return exact.$2;
    final typed = parseDecimal(c.text);
    return typed == null ? null : typed * unit;
  }

  /// The value behind a converted text, unless that was typed over since.
  static double? _behind(TextEditingController c, (String, double)? exact) =>
      exact?.$1 == c.text ? exact?.$2 : null;

  double? _kg(Units units) => _exact(weight, _exactKg, units.kg);
  double? _km(Units units) => _exact(distance, _exactKm, units.km);

  /// Unticked sets are not saved.
  bool done = true;

  Map<String, dynamic> _toJson() => {
    'id': id,
    'weight': weight.text,
    'reps': reps.text,
    'distance': distance.text,
    'kg': _behind(weight, _exactKg),
    'km': _behind(distance, _exactKm),
    'time': time.text,
    'done': done,
  };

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
  WorkoutDraft([Workout? w, this.units = Units.metric, String? id])
    : id = w?.id ?? id ?? _uuid.v4(),
      date = w?.date {
    if (w == null) return;
    name.text = w.name;
    notes.text = w.notes;
    for (final e in w.exercises) {
      if (e.exerciseId == 'running') {
        _runId ??= e.id;
        _runSetId ??= e.sets.firstOrNull?.id;
      } else {
        exercises.add(
          ExerciseDraft(
            e.exerciseId,
            id: e.id,
            sets: [for (final s in e.sets) SetDraft(s, e.exerciseId, units)],
          ),
        );
      }
    }
    _fillRun(w);
  }

  /// A new workout planned after [w]: its exercises, with nothing ticked yet.
  /// The form asks for the distance of a run that has none.
  factory WorkoutDraft.planned(Workout w, Units units) {
    final draft = WorkoutDraft(null, units)..name.text = w.name;
    for (final e in w.exercises) {
      if (e.exerciseId == 'running') continue;
      draft.exercises.add(
        ExerciseDraft(
          e.exerciseId,
          sets: [
            for (final s in e.sets)
              SetDraft.copy(SetDraft(s, e.exerciseId, units))..done = false,
          ],
        ),
      );
    }
    draft._fillRun(w);
    if (draft.hasRunInput) draft.runDone = false;
    return draft;
  }

  /// A draft from [toJson]. One left over from an earlier day keeps that day.
  /// Null when it cannot be read.
  static WorkoutDraft? restore(String json, Units units, DateTime today) {
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      const date = DateOnlyConverter();
      final saved = date.fromJson(map['savedOn'] as String);
      final chosen = map['date'] as String?;
      final draft =
          WorkoutDraft(
              null,
              Units.parse(map['units'] as String),
              map['id'] as String?,
            )
            ..name.text = map['name'] as String
            ..notes.text = map['notes'] as String
            ..date = chosen != null
                ? date.fromJson(chosen)
                : saved == today
                ? null
                : saved;
      for (final (i, text) in (map['run'] as List).cast<String>().indexed) {
        draft._runFields[i].text = text;
      }
      if (map['runKm'] case final num km) {
        draft._exactRunKm = (draft.runDistance.text, km.toDouble());
      }
      draft.runDone = map['runDone'] as bool?;
      for (final e in (map['exercises'] as List).cast<Map<String, dynamic>>()) {
        draft.exercises.add(
          ExerciseDraft(
            e['exerciseId'] as String,
            id: e['id'] as String,
            sets: [
              for (final s in (e['sets'] as List).cast<Map<String, dynamic>>())
                SetDraft._saved(s),
            ],
          ),
        );
      }
      return draft..useUnits(units);
    } on Object {
      return null;
    }
  }

  void _fillRun(Workout w) {
    final (:km, :seconds) = runTotals(w);
    if (km > 0) {
      runDistance.text = inputNumber(km / units.km);
      _exactRunKm = (runDistance.text, km);
    }
    if (seconds >= 3600) runHours.text = '${seconds ~/ 3600}';
    if (seconds > 0) {
      runMinutes.text = '${seconds ~/ 60 % 60}';
      runSeconds.text = '${seconds % 60}';
    }
  }

  String toJson(DateTime today) {
    const converter = DateOnlyConverter();
    final chosen = date;
    return jsonEncode({
      'id': id,
      'savedOn': converter.toJson(today),
      'units': units.saved,
      'date': chosen == null ? null : converter.toJson(chosen),
      'name': name.text,
      'notes': notes.text,
      'run': [for (final c in _runFields) c.text],
      'runKm': SetDraft._behind(runDistance, _exactRunKm),
      'runDone': runDone,
      'exercises': [
        for (final e in exercises)
          {
            'id': e.id,
            'exerciseId': e.exerciseId,
            'sets': [for (final s in e.sets) s._toJson()],
          },
      ],
    });
  }

  /// Of the workout this becomes.
  final String id;

  /// What the weights and distances are typed in.
  Units units;

  /// Rewrites what is typed in [next].
  void useUnits(Units next) {
    if (next == units) return;
    void show(TextEditingController c, double? value, double unit) {
      if (value != null) c.text = inputNumber(value / unit);
    }

    for (final e in exercises) {
      for (final s in e.sets) {
        final (kg, km) = (s._kg(units), s._km(units));
        show(s.weight, kg, next.kg);
        show(s.distance, km, next.km);
        if (kg != null) s._exactKg = (s.weight.text, kg);
        if (km != null) s._exactKm = (s.distance.text, km);
      }
    }
    final run = runKm;
    show(runDistance, run, next.km);
    if (run != null) _exactRunKm = (runDistance.text, run);
    units = next;
  }

  /// Filled in but not ticked: these are not saved.
  int get untickedSets => [
    for (final e in exercises)
      for (final s in e.sets)
        if (!s.done && !s.isEmpty) s,
  ].length;

  bool get untickedRun => hasRunInput && runDone == false;

  /// Puts [sets] in place of what [e] has.
  void fill(ExerciseDraft e, List<WorkoutSet> sets) {
    _removed.addAll(e.sets);
    e.sets
      ..clear()
      ..addAll([
        for (final s in sets) SetDraft.copy(SetDraft(s, e.exerciseId, units)),
      ]);
  }

  final name = TextEditingController();
  final notes = TextEditingController();
  final runDistance = TextEditingController();
  final runHours = TextEditingController();
  final runMinutes = TextEditingController();
  final runSeconds = TextEditingController();
  final exercises = <ExerciseDraft>[];

  /// Whether a planned run is ticked; unticked, it is not saved. Null for a run
  /// that was not planned, which needs no tick.
  bool? runDone;

  /// Null means today.
  DateTime? date;
  (String, double)? _exactRunKm;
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
    runDone,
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
    final km = SetDraft._exact(runDistance, _exactRunKm, units.km);
    return km != null && km >= minDistanceKm ? km : null;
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
    if (hasRunInput && runDone != false) {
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
        final typed = s._kg(units);
        // Without a weight, some exercises are done with the body alone.
        final bodyweight =
            exerciseById(e.exerciseId)?.bodyweightShare != null &&
            (s.weight.text.trim().isEmpty || typed == 0);
        final kg = bodyweight ? null : typed;
        if (!bodyweight && (kg == null || kg > maxWeightKg + 1e-6)) {
          return (null, InputError.weight);
        }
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
        final km = s.distance.text.trim().isEmpty ? null : s._km(units);
        if (s.distance.text.trim().isNotEmpty &&
            (km == null || km < minDistanceKm || km > maxDistanceKm)) {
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
