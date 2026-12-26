import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/coach.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/profile.dart';
import 'package:horsepower/domain/records.dart';
import 'package:horsepower/domain/suggestion.dart';
import 'package:horsepower/domain/workout.dart';

import '../data/test_database.dart';

final today = DateTime.utc(2026, 12, 23);
final now = DateTime.utc(2026, 12, 23, 12);

/// One workout [daysAgo] with the given sets of each exercise.
Workout workout(
  Map<String, List<WorkoutSet>> exercises, {
  int daysAgo = 1,
  DateTime? createdAt,
}) {
  final date = DateTime.utc(2026, 12, 23 - daysAgo);
  return Workout(
    id: 'w$daysAgo',
    name: 'w',
    date: date,
    createdAt: createdAt ?? date,
    exercises: [
      for (final MapEntry(:key, :value) in exercises.entries)
        WorkoutExercise(id: key, exerciseId: key, sets: value),
    ],
  );
}

WorkoutSet lift(double? kg, int reps) =>
    WorkoutSet(id: '$kg x $reps', weightKg: kg, reps: reps);

final List<WorkoutSet> _set = [lift(20, 5)];

CoachPlan? plan({
  Profile? profile,
  CoachAnswers answers = const CoachAnswers(days: 3),
  TrainingExperience? level,
  List<Workout> workouts = const [],
  bool pounds = false,
  int variant = 0,
}) {
  final p =
      profile ?? sampleProfile.copyWith(equipment: const [Equipment.fullGym]);
  return makePlan(
    profile: p,
    answers: answers,
    level: level ?? p.trainingExperience,
    workouts: workouts,
    today: today,
    now: now,
    pounds: pounds,
    variant: variant,
  );
}

void main() {
  group('unlock', () {
    test('counts areas with assisting muscles, not cardio', () {
      final w = workout({'bench_press': _set, 'running': _set});
      expect(coveredAreas(w), {
        MajorArea.chest,
        MajorArea.arms,
        MajorArea.shoulders,
      });
      expect(coveredAreas(workout({'burpee': _set})), isEmpty);
      expect(coveredAreas(workout({'bench_press': []})), isEmpty);
    });

    test('takes one workout: 4 areas are not 5', () {
      expect(bestCoverage([]), isEmpty);
      // Chest, arms, shoulders and core.
      final four = workout({'push_up': _set});
      expect(bestCoverage([four]).length, 4);
      expect(bestCoverage([four]).length, lessThan(areasToUnlock));
      final legs = workout({'squat': _set}, daysAgo: 2);
      expect(bestCoverage([four, legs]).length, 4);
      final five = workout({'push_up': _set, 'squat': _set});
      expect(bestCoverage([legs, five]).length, areasToUnlock);
    });
  });

  test('every ruled out exercise is in the catalog', () {
    expect(ruledOutBy.keys, BodyPart.values);
    for (final id in ruledOutBy.values.expand((ids) => ids)) {
      expect(exerciseById(id), isNotNull, reason: id);
    }
  });

  group('plans', () {
    test('goals and levels give different plans', () {
      final byGoal = {
        for (final g in TrainingGoal.values)
          plan(
            profile: sampleProfile.copyWith(
              goal: g,
              equipment: [Equipment.fullGym],
            ),
          )!.days,
      };
      expect(byGoal.length, TrainingGoal.values.length);
      final byLevel = {
        for (final level in TrainingExperience.values) plan(level: level)!.days,
      };
      expect(byLevel.length, TrainingExperience.values.length);
    });

    test('is the same every time', () {
      expect(plan(), plan());
    });

    test('splits by the number of days', () {
      List<PlanDayKind> kinds(int days) => [
        for (final d in plan(answers: CoachAnswers(days: days))!.days) d.kind,
      ];
      expect(kinds(2), [PlanDayKind.fullBody, PlanDayKind.fullBody]);
      expect(kinds(3), List.filled(3, PlanDayKind.fullBody));
      expect(kinds(4), [
        PlanDayKind.upper,
        PlanDayKind.lower,
        PlanDayKind.upper,
        PlanDayKind.lower,
      ]);
      expect(kinds(5), [
        PlanDayKind.push,
        PlanDayKind.pull,
        PlanDayKind.lower,
        PlanDayKind.upper,
        PlanDayKind.lower,
      ]);
    });

    test('the next plan has other exercises, but the same main ones', () {
      List<List<String>> ids(int variant, int days, TrainingExperience level) =>
          [
            for (final d in plan(
              answers: CoachAnswers(days: days),
              level: level,
              variant: variant,
            )!.days)
              [for (final e in d.exercises) e.exerciseId],
          ];
      for (final level in TrainingExperience.values) {
        for (var days = 2; days <= 5; days++) {
          for (var v = 0; v < 6; v++) {
            final (a, b) = (ids(v, days, level), ids(v + 1, days, level));
            expect(a, isNot(b), reason: '$level, $days days, $v');
            expect(
              [for (final day in a) day.first],
              [for (final day in b) day.first],
            );
            for (final day in a) {
              expect(day.toSet(), hasLength(day.length));
            }
            expect(ids(v, days, level), a);
          }
        }
      }
    });

    test('every variant of a short beginner week covers all six areas', () {
      for (final gear in [Equipment.fullGym, Equipment.bodyweight]) {
        for (var v = 0; v < 6; v++) {
          final made = plan(
            profile: sampleProfile.copyWith(equipment: [gear]),
            answers: const CoachAnswers(days: 2),
            level: TrainingExperience.beginner,
            variant: v,
          )!;
          expect(
            {
              for (final d in made.days)
                ...coveredAreas(
                  workout({for (final e in d.exercises) e.exerciseId: _set}),
                ),
            },
            MajorArea.values.toSet(),
            reason: '$gear $v',
          );
        }
      }
    });

    test('covers all six areas in a beginner week of two days', () {
      for (final equipment in [
        [Equipment.fullGym],
        [Equipment.bodyweight],
      ]) {
        final week = plan(
          profile: sampleProfile.copyWith(equipment: equipment),
          answers: const CoachAnswers(days: 2),
          level: TrainingExperience.beginner,
        )!;
        final areas = {
          for (final d in week.days)
            ...coveredAreas(
              workout({for (final e in d.exercises) e.exerciseId: _set}),
            ),
        };
        expect(areas, MajorArea.values.toSet(), reason: '$equipment');
      }
    });

    test('adds cardio by goal', () {
      List<bool> cardio(TrainingGoal goal) => [
        for (final d in plan(
          profile: sampleProfile.copyWith(
            goal: goal,
            equipment: [Equipment.fullGym],
          ),
        )!.days)
          exerciseById(d.exercises.last.exerciseId)!.category ==
              ExerciseCategory.cardio,
      ];
      expect(cardio(TrainingGoal.endurance), [true, true, true]);
      expect(cardio(TrainingGoal.weightLoss), [true, true, true]);
      expect(cardio(TrainingGoal.health), [false, false, true]);
      expect(cardio(TrainingGoal.strength), [false, false, false]);
      expect(cardio(TrainingGoal.muscle), [false, false, false]);
    });

    test('never holds a ruled out, impossible or repeated exercise', () {
      const injuries = <Set<BodyPart>>[
        {},
        {BodyPart.shoulder},
        {BodyPart.elbowWrist},
        {BodyPart.lowerBack},
        {BodyPart.hip},
        {BodyPart.knee},
        {BodyPart.ankle},
        {BodyPart.shoulder, BodyPart.knee},
        {BodyPart.elbowWrist, BodyPart.lowerBack},
        {...BodyPart.values},
      ];
      const equipmentSets = <List<Equipment>>[
        [],
        [Equipment.fullGym],
        [Equipment.bodyweight],
        [Equipment.treadmill],
        [Equipment.dumbbells],
        [Equipment.barbell, Equipment.pullUpBar],
        [Equipment.bands, Equipment.kettlebells],
        [Equipment.machines],
      ];
      var built = 0;
      for (final hurt in injuries) {
        for (var days = 2; days <= 5; days++) {
          for (final equipment in equipmentSets) {
            for (final goal in TrainingGoal.values) {
              for (final level in TrainingExperience.values) {
                final p = plan(
                  profile: sampleProfile.copyWith(
                    goal: goal,
                    equipment: equipment,
                  ),
                  answers: CoachAnswers(days: days, injuries: hurt),
                  level: level,
                );
                final why = '$hurt $days $equipment $goal $level';
                // One sore part never leaves a gym without a plan.
                if (hurt.length < 2 && equipment.contains(Equipment.fullGym)) {
                  expect(p, isNotNull, reason: why);
                }
                if (p == null) continue;
                built++;
                expect(p.days.length, days, reason: why);
                for (final day in p.days) {
                  final ids = [for (final e in day.exercises) e.exerciseId];
                  expect(ids.toSet().length, ids.length, reason: why);
                  var strength = 0;
                  for (final id in ids) {
                    final x = exerciseById(id)!;
                    expect(canDo(x, equipment), isTrue, reason: '$why $id');
                    for (final part in hurt) {
                      expect(ruledOutBy[part], isNot(contains(id)));
                    }
                    if (level == TrainingExperience.beginner) {
                      expect(notForBeginners, isNot(contains(id)));
                      expect(['dip', 'kettlebell_swing'], isNot(contains(id)));
                    }
                    if (x.category != ExerciseCategory.cardio) strength++;
                  }
                  expect(
                    strength,
                    inInclusiveRange(2, 4 + level.index),
                    reason: why,
                  );
                }
              }
            }
          }
        }
      }
      expect(built, greaterThan(1000));
    });

    test('gives none when too little is left', () {
      expect(
        plan(
          profile: sampleProfile.copyWith(equipment: [Equipment.bodyweight]),
          answers: const CoachAnswers(days: 3, injuries: {...BodyPart.values}),
        ),
        isNull,
      );
    });

    test('times holds and cardio, and asks 8 reps of small lifts', () {
      final day = plan(
        profile: sampleProfile.copyWith(
          goal: TrainingGoal.health,
          equipment: [Equipment.fullGym],
        ),
        answers: const CoachAnswers(days: 2),
      )!.days.last.exercises;
      expect(day.last.seconds, 20 * 60);
      final strong = plan()!.days.first.exercises;
      PlannedExercise of(String id) =>
          strong.singleWhere((e) => e.exerciseId == id);
      expect(of('squat').reps, 5);
      expect(of('barbell_row').reps, 8);
      expect(of('plank').seconds, 30);
      expect(of('plank').reps, isNull);
    });
  });

  group('weights', () {
    double? kg(
      String id,
      List<WorkoutSet> sets, {
      int daysAgo = 1,
      bool pounds = false,
    }) => plan(
      workouts: [
        workout({id: sets}, daysAgo: daysAgo),
      ],
      pounds: pounds,
    )!.days.first.exercises.singleWhere((e) => e.exerciseId == id).kg;

    // The plan of the sample profile asks for 4 sets of 5.
    List<WorkoutSet> four(double kg, int reps) => [
      for (var i = 0; i < 4; i++) lift(kg, reps),
    ];

    test('go up when the reps were made', () {
      expect(kg('squat', four(100, 5)), 105);
      expect(kg('squat', four(100, 8)), 105);
      expect(kg('bench_press', four(60, 5)), 62.5);
      expect(kg('bench_press', four(12, 5)), 13);
      // The top weight counts, not the warm-up.
      expect(kg('squat', [lift(60, 10), ...four(100, 5)]), 105);
    });

    test('hold just below the reps', () {
      expect(kg('squat', [lift(100, 5), lift(100, 4)]), 100);
      expect(kg('squat', four(100, 3)), 100);
    });

    test('are converted from far-off reps', () {
      expect(kg('squat', [lift(100, 2)]), 85);
      expect(kg('squat', [lift(100, 12)]), 112.5);
    });

    test('drop after four weeks and never rise', () {
      expect(kg('squat', four(100, 5), daysAgo: 28), 105);
      expect(kg('squat', four(100, 5), daysAgo: 29), 90);
      expect(kg('squat', [lift(100, 12)], daysAgo: 29), 90);
    });

    test('step and round in pounds', () {
      const lb = 0.45359237;
      double? pounds(String id, double weight) =>
          kg(id, four(weight * lb, 5), pounds: true)! / lb;
      expect(pounds('squat', 200), closeTo(210, 1e-6));
      expect(pounds('bench_press', 100), closeTo(105, 1e-6));
      expect(pounds('bench_press', 30), closeTo(32, 1e-6));
      // Lifted in kilograms: 71.65 lb is not on any bar.
      expect(pounds('bench_press', 32.5 / lb), closeTo(75, 1e-6));
      expect(kg('bench_press', four(32.5, 4), pounds: true)! / lb, 70);
      // Odd weights typed by the user stay.
      expect(kg('bench_press', four(61.2, 4)), 61.2);
      expect(kg('bench_press', four(52 * lb, 4), pounds: true)! / lb, 52);
    });

    test('do not rise from fewer sets than planned', () {
      expect(kg('squat', [lift(100, 5), lift(100, 5)]), 100);
      // One heavy set: lighter for four of them.
      expect(kg('squat', [lift(180, 5)]), 170);
      expect(kg('squat', [lift(100, 8)]), 100);
    });

    test('grow in small steps while light', () {
      expect(kg('squat', four(20, 5)), 22.5);
      expect(kg('squat', four(50, 5)), 55);
    });

    test('are left out without a weight to go by', () {
      expect(kg('squat', [lift(null, 10)]), isNull);
      expect(kg('squat', [lift(0, 10)]), isNull);
      expect(kg('bench_press', []), isNull);
    });
  });

  group('level', () {
    TrainingExperience level(
      TrainingExperience stated,
      List<Workout> history, {
      Gender gender = Gender.male,
    }) => currentLevel(
      sampleProfile.copyWith(
        weightKg: 100,
        gender: gender,
        trainingExperience: stated,
      ),
      currentRecords(
        replayRecords(history, fallbackBodyweightKg: 100, fallbackAge: 30),
      ),
    );
    List<Workout> single(String id, double? kg) => [
      workout({
        id: [lift(kg, 1)],
      }),
    ];
    const beginner = TrainingExperience.beginner;
    const intermediate = TrainingExperience.intermediate;
    const advanced = TrainingExperience.advanced;

    test('moves one step at most towards the lifts', () {
      expect(level(beginner, single('bench_press', 130)), intermediate);
      expect(level(advanced, single('bench_press', 50)), intermediate);
      expect(level(intermediate, single('deadlift', 200)), advanced);
      expect(level(intermediate, single('squat', 100)), intermediate);
      expect(level(beginner, single('squat', 99)), beginner);
    });

    test('has lower thresholds for women and others', () {
      expect(
        level(beginner, single('squat', 65), gender: Gender.female),
        intermediate,
      );
      expect(
        level(beginner, single('squat', 80), gender: Gender.other),
        intermediate,
      );
      expect(
        level(beginner, single('squat', 79), gender: Gender.other),
        beginner,
      );
    });

    test('stays as stated without a weighted lift', () {
      expect(level(advanced, []), advanced);
      // A squat with the body alone makes no record.
      expect(level(advanced, single('squat', null)), advanced);
    });
  });

  group('limits', () {
    final made = plan()!;

    bool can(
      int after, {
      CoachAnswers? saved = const CoachAnswers(days: 3),
      int? days = 3,
      Set<BodyPart>? injuries = const {},
      bool pro = false,
      bool failed = false,
    }) => canMakePlan(
      saved,
      days: days,
      injuries: injuries,
      today: today.add(Duration(days: after)),
      last: today,
      pro: pro,
      failed: failed,
    );

    test('free is a week, Pro a day', () {
      expect(can(0), isFalse);
      expect(can(6), isFalse);
      expect(can(7), isTrue);
      expect(can(0, pro: true), isFalse);
      expect(can(1, pro: true), isTrue);
      expect(
        canMakePlan(
          null,
          days: null,
          injuries: null,
          today: today,
          last: null,
          pro: false,
        ),
        isTrue,
      );
    });

    test('deleting the plan does not shorten the wait', () {
      expect(can(6, saved: null, injuries: {BodyPart.knee}), isFalse);
      expect(can(7, saved: null), isTrue);
      expect(can(0, saved: null, pro: true), isFalse);
      expect(can(1, saved: null, pro: true), isTrue);
    });

    test('changed injuries are always allowed, for as many days', () {
      expect(can(0, injuries: {BodyPart.knee}), isTrue);
      expect(can(0, injuries: {BodyPart.knee}, days: 5), isFalse);
      // Not answered is not changed.
      expect(can(0, injuries: null), isFalse);
    });

    test('a date from a wrong clock does not block', () {
      expect(can(0), isFalse);
      expect(can(-1), isFalse);
      expect(can(-2), isTrue);
    });

    test('answers that left no plan can be corrected', () {
      expect(can(0, failed: true), isTrue);
      expect(can(0, failed: true, days: 5), isFalse);
    });

    test('adjusting takes three workouts saved after the plan', () {
      List<Workout> after(int n) => [
        for (var i = 0; i < n; i++)
          workout({}, createdAt: now.add(Duration(hours: i + 1))),
        workout({}, createdAt: now.subtract(const Duration(hours: 1))),
      ];
      expect(canAdjust(made, after(2)), isFalse);
      expect(canAdjust(made, after(3)), isTrue);
      expect(canAdjust(made.copyWith(adjusted: true), after(3)), isFalse);
    });
  });

  test('a plan survives JSON', () {
    final made = plan(
      answers: const CoachAnswers(days: 5, injuries: {BodyPart.hip}),
    )!;
    expect(
      CoachPlan.fromJson(
        jsonDecode(jsonEncode(made.toJson())) as Map<String, dynamic>,
      ),
      made,
    );
  });
}
