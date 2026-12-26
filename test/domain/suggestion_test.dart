import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/coach.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/suggestion.dart';

void main() {
  final all = MuscleGroup.values.toSet();
  WorkoutFocus without(Set<MuscleGroup> missed) =>
      suggestFocus(all.difference(missed)).focus;

  test('upper body only -> lower body', () {
    expect(
      suggestFocus({MuscleGroup.chest, MuscleGroup.core}).focus,
      WorkoutFocus.lowerBody,
    );
  });

  test('a missed leg group -> leg, before back and chest', () {
    for (final m in [
      MuscleGroup.quads,
      MuscleGroup.hamstrings,
      MuscleGroup.glutes,
    ]) {
      expect(
        without({m, MuscleGroup.back, MuscleGroup.chest}),
        WorkoutFocus.leg,
      );
    }
  });

  test('back -> pull, then chest -> push, then cardio', () {
    expect(without({MuscleGroup.back, MuscleGroup.chest}), WorkoutFocus.pull);
    expect(without({MuscleGroup.chest, MuscleGroup.cardio}), WorkoutFocus.push);
    expect(without({MuscleGroup.cardio}), WorkoutFocus.cardio);
  });

  test('otherwise balanced', () {
    expect(without({}), WorkoutFocus.balanced);
    expect(without({MuscleGroup.biceps}), WorkoutFocus.balanced);
  });

  test('empty week -> leg, all groups missed', () {
    final s = suggestFocus({});
    expect(s.focus, WorkoutFocus.leg);
    expect(s.missed, MuscleGroup.values);
  });

  test('only what the equipment allows', () {
    for (final e in Equipment.values) {
      for (final trained in [
        <MuscleGroup>{},
        {MuscleGroup.chest},
        all.difference({MuscleGroup.back}),
        all.difference({MuscleGroup.chest}),
      ]) {
        final s = suggestFocus(trained, equipment: [e]);
        expect(s.exerciseIds.length, greaterThan(1), reason: '$e ${s.focus}');
        for (final id in s.exerciseIds) {
          expect(canDo(exerciseById(id)!, [e]), isTrue, reason: '$e $id');
        }
      }
    }
    expect(suggestFocus({}, equipment: [Equipment.bodyweight]).exerciseIds, [
      'squat',
      'calf_raise',
      'lunge',
      'glute_bridge',
    ]);
  });

  test('beginners get three simple exercises', () {
    final s = suggestFocus({}, experience: TrainingExperience.beginner);
    expect(s.exerciseIds, ['squat', 'leg_press', 'calf_raise']);
    expect(s.sets.sets, 3);
  });

  test('the goal sets the repetitions, and adds cardio', () {
    ({int reps, int sets}) of(TrainingGoal g) => suggestFocus({}, goal: g).sets;
    expect(of(TrainingGoal.strength), (sets: 4, reps: 5));
    expect(of(TrainingGoal.endurance), (sets: 3, reps: 15));
    expect(
      suggestFocus({}, goal: TrainingGoal.weightLoss).exerciseIds.last,
      'running',
    );
  });

  test('suggested ids are in the catalog', () {
    for (final trained in [
      <MuscleGroup>{},
      {MuscleGroup.chest},
      all.difference({MuscleGroup.back}),
      all.difference({MuscleGroup.chest}),
      all.difference({MuscleGroup.cardio}),
    ]) {
      final ids = suggestFocus(trained).exerciseIds;
      expect(ids, isNotEmpty);
      expect(ids.map(exerciseById), everyElement(isNotNull));
    }
  });

  test('ruled-out exercises are never suggested', () {
    final out = ruledOutExercises({BodyPart.knee});
    for (final trained in [
      <MuscleGroup>{},
      {MuscleGroup.chest},
      all.difference({MuscleGroup.cardio}),
    ]) {
      for (final goal in TrainingGoal.values) {
        final s = suggestFocus(trained, goal: goal, ruledOut: out);
        expect(s.exerciseIds.where(out.contains), isEmpty);
      }
    }
  });
}
