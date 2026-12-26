import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:horsepower/domain/calendar.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/date_only.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/personal_record.dart';
import 'package:horsepower/domain/profile.dart';
import 'package:horsepower/domain/stats/formulas.dart';
import 'package:horsepower/domain/suggestion.dart';
import 'package:horsepower/domain/workout.dart';

part 'coach.freezed.dart';
part 'coach.g.dart';

// The test coach: fixed rules that run on the phone, no AI.

enum MajorArea { chest, back, shoulders, arms, legs, core }

const Map<MuscleGroup, MajorArea> _areaOf = {
  MuscleGroup.chest: MajorArea.chest,
  MuscleGroup.back: MajorArea.back,
  MuscleGroup.shoulders: MajorArea.shoulders,
  MuscleGroup.biceps: MajorArea.arms,
  MuscleGroup.triceps: MajorArea.arms,
  MuscleGroup.quads: MajorArea.legs,
  MuscleGroup.hamstrings: MajorArea.legs,
  MuscleGroup.glutes: MajorArea.legs,
  MuscleGroup.calves: MajorArea.legs,
  MuscleGroup.core: MajorArea.core,
};

/// Areas [workout] worked, assisting muscles included. Cardio does not count.
Set<MajorArea> coveredAreas(Workout workout) => {
  for (final e in workout.exercises)
    if (e.sets.isNotEmpty)
      if (exerciseById(e.exerciseId) case final x?
          when x.category != ExerciseCategory.cardio)
        for (final m in x.muscles) ?_areaOf[m],
};

const areasToUnlock = 5;

/// The most areas any one of the [workouts] covered.
Set<MajorArea> bestCoverage(Iterable<Workout> workouts) {
  var best = <MajorArea>{};
  for (final w in workouts) {
    final covered = coveredAreas(w);
    if (covered.length > best.length) best = covered;
  }
  return best;
}

enum BodyPart { shoulder, elbowWrist, lowerBack, hip, knee, ankle }

/// The exercises that load a part, and so are left out when it hurts.
const ruledOutBy = <BodyPart, Set<String>>{
  BodyPart.shoulder: {
    'bench_press', 'incline_db_press', 'overhead_press', 'shoulder_press', //
    'dip', 'pike_push_up', 'push_up', 'db_bench_press', 'chest_fly',
    'lateral_raise', 'pull_up', 'chin_up', 'lat_pulldown', 'face_pull',
    'kettlebell_swing', 'burpee', 'swimming', 'side_plank',
  },
  BodyPart.elbowWrist: {
    'bench_press', 'incline_db_press', 'overhead_press', 'shoulder_press', //
    'triceps_pushdown', 'pull_up', 'chin_up', 'lat_pulldown', 'barbell_row',
    'db_row', 'seated_row', 'deadlift', 'romanian_deadlift', 'bicep_curl',
    'hammer_curl', 'push_up', 'pike_push_up', 'dip', 'db_bench_press',
    'kettlebell_swing', 'goblet_squat', 'bird_dog', 'burpee', 'side_plank',
    'plank', 'rowing_machine', 'swimming',
  },
  BodyPart.lowerBack: {
    'deadlift', 'romanian_deadlift', 'barbell_row', 'squat', 'goblet_squat', //
    'kettlebell_swing', 'overhead_press', 'superman', 'sit_up',
    'russian_twist', 'leg_raise', 'hip_thrust', 'burpee', 'rowing_machine',
    'running', 'jump_rope',
  },
  BodyPart.hip: {
    'squat', 'goblet_squat', 'lunge', 'bulgarian_split_squat', 'step_up', //
    'leg_press', 'deadlift', 'romanian_deadlift', 'hip_thrust',
    'glute_bridge', 'kettlebell_swing', 'leg_raise', 'sit_up', 'running',
    'jump_rope', 'burpee', 'rowing_machine',
  },
  BodyPart.knee: {
    'squat', 'goblet_squat', 'lunge', 'bulgarian_split_squat', 'step_up', //
    'leg_press', 'leg_extension', 'running', 'jump_rope', 'burpee',
    'rowing_machine',
  },
  BodyPart.ankle: {
    'calf_raise', 'lunge', 'bulgarian_split_squat', 'step_up', 'running', //
    'jump_rope', 'walking', 'burpee', 'squat', 'goblet_squat',
  },
};

/// All exercises that load any of the [injuries].
Set<String> ruledOutExercises(Set<BodyPart> injuries) => {
  for (final part in injuries) ...ruledOutBy[part]!,
};

/// Body weights lifted (estimated single rep) from which a lift looks
/// intermediate and advanced. Rough rules of thumb, not a standard.
const Map<RecordType, (double, double)> _levelRatios = {
  RecordType.benchE1rm: (0.75, 1.25),
  RecordType.squatE1rm: (1.0, 1.75),
  RecordType.deadliftE1rm: (1.25, 2.0),
};

/// The stated experience, moved at most one step towards what the best of
/// bench press, squat and deadlift shows. A squat without added weight makes
/// no record, so it is no evidence.
TrainingExperience currentLevel(
  Profile profile,
  Map<RecordType, PersonalRecord> records,
) {
  final stated = profile.trainingExperience;
  final factor = switch (profile.gender) {
    Gender.male => 1.0,
    Gender.female => 0.65,
    Gender.other => 0.8,
  };
  int? shown;
  for (final MapEntry(key: type, value: (mid, high)) in _levelRatios.entries) {
    final record = records[type];
    if (record == null || profile.weightKg <= 0) continue;
    final ratio = record.value / profile.weightKg + 1e-9;
    final level = ratio >= high * factor
        ? 2
        : ratio >= mid * factor
        ? 1
        : 0;
    shown = math.max(shown ?? 0, level);
  }
  if (shown == null) return stated;
  return TrainingExperience.values[stated.index + (shown - stated.index).sign];
}

@freezed
abstract class CoachAnswers with _$CoachAnswers {
  const factory CoachAnswers({
    /// Training days a week, 2 to 5.
    required int days,
    @Default(<BodyPart>{}) Set<BodyPart> injuries,
  }) = _CoachAnswers;

  factory CoachAnswers.fromJson(Map<String, dynamic> json) =>
      _$CoachAnswersFromJson(json);
}

@freezed
abstract class PlannedExercise with _$PlannedExercise {
  const factory PlannedExercise({
    required String exerciseId,
    required int sets,
    int? reps,
    int? seconds,
    double? kg,
  }) = _PlannedExercise;

  factory PlannedExercise.fromJson(Map<String, dynamic> json) =>
      _$PlannedExerciseFromJson(json);
}

enum PlanDayKind { fullBody, upper, lower, push, pull }

@freezed
abstract class PlanDay with _$PlanDay {
  const factory PlanDay({
    required PlanDayKind kind,
    required List<PlannedExercise> exercises,
  }) = _PlanDay;

  factory PlanDay.fromJson(Map<String, dynamic> json) =>
      _$PlanDayFromJson(json);
}

@freezed
abstract class CoachPlan with _$CoachPlan {
  const factory CoachPlan({
    /// The instant; workouts saved after it count towards adjusting.
    required DateTime createdAt,

    /// The calendar date; the plan limit counts from it.
    @DateOnlyConverter() required DateTime createdOn,
    required CoachAnswers answers,
    required TrainingGoal goal,
    required TrainingExperience level,
    required List<PlanDay> days,
    @Default(false) bool adjusted,

    /// Which of the exercises that suit the user it took. See [makePlan].
    @Default(0) int variant,
  }) = _CoachPlan;

  factory CoachPlan.fromJson(Map<String, dynamic> json) =>
      _$CoachPlanFromJson(json);
}

// Each slot lists its exercises best first; each day lists its slots most
// important first, since beginners get only the first four.
const _squat = ['squat', 'leg_press', 'goblet_squat', 'leg_extension'];
const _hinge = [
  'deadlift', 'romanian_deadlift', 'hip_thrust', 'glute_bridge', //
  'leg_curl', 'kettlebell_swing', 'superman',
];
const _horizontalPush = [
  'bench_press', 'db_bench_press', 'incline_db_press', 'push_up', //
  'chest_fly', 'dip',
];
const _verticalPush = ['overhead_press', 'shoulder_press', 'pike_push_up'];
const _horizontalPull = [
  'barbell_row', 'seated_row', 'db_row', 'face_pull', 'superman', //
];
const _verticalPull = ['lat_pulldown', 'pull_up', 'chin_up', 'superman'];
const _biceps = ['bicep_curl', 'hammer_curl', 'chin_up'];
const _triceps = ['triceps_pushdown', 'dip', 'push_up'];
const List<String> _sideShoulder = ['lateral_raise'];
const _calves = ['calf_raise'];
const _singleLeg = [
  'lunge', 'bulgarian_split_squat', 'step_up', 'glute_bridge', //
];
const _core = [
  'plank', 'crunch', 'bird_dog', 'side_plank', 'sit_up', 'leg_raise', //
  'russian_twist',
];

/// Full-body days take turns, so that a week of even two short days covers all
/// six areas.
const List<List<List<String>>> _fullBody = [
  [
    _squat, _horizontalPush, _horizontalPull, _core, //
    _verticalPush, _hinge, _biceps, _calves,
  ],
  [
    _hinge, _verticalPush, _verticalPull, _horizontalPush, //
    _core, _singleLeg, _triceps, _sideShoulder,
  ],
  [
    _singleLeg, _horizontalPush, _horizontalPull, _core, //
    _verticalPull, _squat, _sideShoulder, _triceps,
  ],
];

// The second core slot keeps a day from running out when something hurts.
const List<List<String>> _upper = [
  _horizontalPush, _horizontalPull, _verticalPush, _verticalPull, //
  _biceps, _triceps, _core, _sideShoulder, _core,
];
const List<List<String>> _lower = [
  _squat,
  _hinge,
  _singleLeg,
  _core,
  _calves,
  _core,
];
const List<List<String>> _push = [
  _horizontalPush, _verticalPush, _triceps, _horizontalPush, //
  _sideShoulder, _core, _core,
];
const List<List<String>> _pull = [
  _verticalPull, _horizontalPull, _biceps, _horizontalPull, //
  _core, _biceps, _core,
];

const Map<int, List<PlanDayKind>> _splits = {
  2: [PlanDayKind.fullBody, PlanDayKind.fullBody],
  3: [PlanDayKind.fullBody, PlanDayKind.fullBody, PlanDayKind.fullBody],
  4: [
    PlanDayKind.upper, PlanDayKind.lower, //
    PlanDayKind.upper, PlanDayKind.lower,
  ],
  5: [
    PlanDayKind.push, PlanDayKind.pull, PlanDayKind.lower, //
    PlanDayKind.upper, PlanDayKind.lower,
  ],
};

/// How many of a slot's best exercises take turns between plans.
const _rotated = 3;

/// A week of training, or null when the injuries and equipment leave a day
/// with fewer than two strength exercises. [workouts] are newest first.
///
/// Another [variant] brings other exercises for the same muscles. The first of
/// each day stays, so that its weight can grow.
CoachPlan? makePlan({
  required Profile profile,
  required CoachAnswers answers,
  required TrainingExperience level,
  required List<Workout> workouts,
  required DateTime today,
  required DateTime now,
  bool pounds = false,
  int variant = 0,
}) {
  final goal = profile.goal;
  final beginner = level == TrainingExperience.beginner;
  final (:sets, :reps) = setsFor(goal, level);
  final perDay = 4 + level.index;

  final ruledOut = ruledOutExercises(answers.injuries);

  bool fits(String id) =>
      canDo(exerciseById(id)!, profile.equipment) &&
      !ruledOut.contains(id) &&
      !(beginner &&
          (notForBeginners.contains(id) ||
              id == 'kettlebell_swing' ||
              id == 'dip'));

  final usedThisWeek = <String>{};
  String? pick(List<String> candidates, Set<String> today) {
    var left = [
      for (final id in candidates)
        if (!today.contains(id) && fits(id)) id,
    ];
    if (today.isNotEmpty && left.isNotEmpty) {
      // Only among the best: the last ones are for when little else is left.
      final best = left.take(_rotated).toList();
      final skip = variant % best.length;
      left = [...best.skip(skip), ...best.take(skip), ...left.skip(_rotated)];
    }
    final id =
        left.where((id) => !usedThisWeek.contains(id)).firstOrNull ??
        left.firstOrNull;
    if (id != null) {
      today.add(id);
      usedThisWeek.add(id);
    }
    return id;
  }

  PlannedExercise planned(String id) {
    if (isTimedHold(id)) {
      return PlannedExercise(
        exerciseId: id,
        sets: sets,
        seconds: const [20, 30, 45][level.index],
      );
    }
    final exercise = exerciseById(id)!;
    final target = exercise.lift == null ? math.max(reps, 8) : reps;
    return PlannedExercise(
      exerciseId: id,
      sets: sets,
      reps: target,
      kg: exercise.tracking == ExerciseTracking.weightReps
          ? _suggestedKg(workouts, id, sets, target, today, pounds: pounds)
          : null,
    );
  }

  final cardio = beginner
      ? const ['walking', 'cycling', 'elliptical', 'running', 'rowing_machine']
      : const ['running', 'cycling', 'elliptical', 'rowing_machine', 'walking'];
  final kinds = _splits[answers.days]!;
  var fullBodyDays = 0;
  final week = [
    for (final kind in kinds)
      (
        chosen: <String>{},
        slots: switch (kind) {
          PlanDayKind.fullBody => _fullBody[fullBodyDays++],
          PlanDayKind.upper => _upper,
          PlanDayKind.lower => _lower,
          PlanDayKind.push => _push,
          PlanDayKind.pull => _pull,
        },
      ),
  ];
  // The first of every day comes before all others, so that what rotates can't
  // take it.
  final used = [
    for (final (:chosen, :slots) in week)
      slots.indexWhere((slot) => pick(slot, chosen) != null) + 1,
  ];
  final days = <PlanDay>[];
  for (final (i, kind) in kinds.indexed) {
    final (:chosen, :slots) = week[i];
    for (final slot in slots.skip(used[i])) {
      if (chosen.length == perDay) break;
      pick(slot, chosen);
    }
    if (chosen.length < 2) return null;
    final withCardio = switch (goal) {
      TrainingGoal.endurance || TrainingGoal.weightLoss => true,
      TrainingGoal.health => i == kinds.length - 1,
      TrainingGoal.strength || TrainingGoal.muscle => false,
    };
    final strength = [for (final id in chosen) planned(id)];
    final run = withCardio ? pick(cardio, chosen) : null;
    days.add(
      PlanDay(
        kind: kind,
        exercises: [
          ...strength,
          if (run != null)
            PlannedExercise(
              exerciseId: run,
              sets: 1,
              seconds: const [15, 20, 30][level.index] * 60,
            ),
        ],
      ),
    );
  }
  return CoachPlan(
    createdAt: now,
    createdOn: today,
    answers: answers,
    goal: goal,
    level: level,
    days: days,
    variant: variant,
  );
}

const _lbKg = 0.45359237;

/// [x] kilograms or pounds, down to what the plates allow.
double _onPlates(double x, {required bool pounds}) {
  final grid = x < (pounds ? 45 : 20)
      ? (pounds ? 2.0 : 1.0)
      : (pounds ? 5.0 : 2.5);
  return math.max(grid, (x / grid + 1e-6).floorToDouble() * grid);
}

/// [kg] as someone who reads pounds or kilograms can load it. Only a weight
/// from the other unit, such as 71.65 lb, is rounded; one typed as 52 stays.
double plateKg(double kg, {required bool pounds}) {
  final unit = pounds ? _lbKg : 1.0;
  final x = kg / unit;
  final typed = [4, 10].any((n) => (x - (x * n).round() / n).abs() < 0.001);
  return typed ? kg : _onPlates(x, pounds: pounds) * unit;
}

/// The weight for [sets] of [target] reps, from the last time the exercise was
/// done. Null without a weight to go by.
double? _suggestedKg(
  List<Workout> workouts,
  String id,
  int sets,
  int target,
  DateTime today, {
  required bool pounds,
}) {
  final last = lastTime(workouts, id);
  if (last == null) return null;
  final weighted = [
    for (final s in last.sets)
      if ((s.weightKg ?? 0) > 0 && (s.reps ?? 0) > 0) s,
  ];
  if (weighted.isEmpty) return null;

  // Steps and rounding follow the plates of the unit the user reads.
  final unit = pounds ? _lbKg : 1.0;
  final smallBelow = pounds ? 45 : 20;
  double rounded(double x) => _onPlates(x, pounds: pounds);

  final topKg = weighted.map((s) => s.weightKg!).reduce(math.max);
  final top = plateKg(topKg, pounds: pounds) / unit;
  final atTop = [
    for (final s in weighted)
      if (s.weightKg == topKg) s.reps!,
  ];
  final reps = atTop.reduce(math.min);
  final stale = last.date.isBefore(addDays(today, -28));
  double next;
  // One heavy set does not show what several sets of it would take.
  final single = atTop.length == 1 && sets > 1;
  if (!single && reps >= target - 2 && reps <= target + 3) {
    // A light squat or deadlift would grow too fast in big steps.
    final big =
        (id == 'squat' || id == 'deadlift') && top >= (pounds ? 110 : 50);
    final step = top < smallBelow
        ? (pounds ? 2 : 1)
        : big
        ? (pounds ? 10 : 5)
        : (pounds ? 5 : 2.5);
    next = !stale && reps >= target && atTop.length >= sets ? top + step : top;
  } else {
    final max = weighted
        .map((s) => estimateOneRepMax(s.weightKg!, s.reps!))
        .reduce(math.max);
    // Aims two reps short of failure.
    next = rounded(max / (1 + (math.min(target, 12) + 2) / 30) / unit);
    if (single && reps <= target + 3) next = math.min(next, top);
  }
  // After a break: lighter than before, never heavier.
  if (stale) next = rounded(math.min(next, top) * 0.9);
  return next * unit;
}

/// Days until the next new plan.
const freePlanEvery = 7;
const proPlanEvery = 1;

/// When a new plan is possible after one made on [last].
DateTime nextPlanOn(DateTime last, {required bool pro}) =>
    addDays(last, pro ? proPlanEvery : freePlanEvery);

/// Whether the wait after a plan made on [last] still runs. A date past
/// tomorrow, which flying west can bring, came from a wrong clock.
bool waitsForPlan(
  DateTime? last, {
  required DateTime today,
  required bool pro,
}) =>
    last != null &&
    !last.isAfter(addDays(today, 1)) &&
    today.isBefore(nextPlanOn(last, pro: pro));

/// Whether a plan can be made now. [last] is when the last new one was made and
/// [saved] its answers, null once it is deleted.
///
/// Changed injuries always allow another one, for as many days: the old one may
/// hurt. So does [failed], when the saved answers left no plan at all.
bool canMakePlan(
  CoachAnswers? saved, {
  required int? days,
  required Set<BodyPart>? injuries,
  required DateTime today,
  required DateTime? last,
  required bool pro,
  bool failed = false,
}) {
  if (!waitsForPlan(last, today: today, pro: pro)) return true;
  if (saved == null || (days != null && days != saved.days)) return false;
  if (failed) return true;
  final old = saved.injuries;
  return injuries != null &&
      (injuries.length != old.length || !injuries.containsAll(old));
}

const workoutsBeforeAdjusting = 3;

int workoutsSince(CoachPlan plan, Iterable<Workout> workouts) =>
    workouts.where((w) => w.createdAt.isAfter(plan.createdAt)).length;

bool canAdjust(CoachPlan plan, Iterable<Workout> workouts) =>
    !plan.adjusted && workoutsSince(plan, workouts) >= workoutsBeforeAdjusting;
