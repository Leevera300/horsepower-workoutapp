import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/exercise.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:horsepower/domain/personal_record.dart';
import 'package:horsepower/domain/profile.dart';
import 'package:horsepower/domain/user_stats.dart';
import 'package:horsepower/domain/workout.dart';

const _id = '00000000-0000-4000-8000-000000000001';

void roundTrip<T>(
  T m,
  Map<String, dynamic> Function(T) toJson,
  T Function(Map<String, dynamic>) fromJson,
) {
  final json = jsonDecode(jsonEncode(toJson(m))) as Map<String, dynamic>;
  expect(fromJson(json), m);
}

void main() {
  final t = DateTime.utc(2026, 12, 2, 8, 30);
  final d = DateTime.utc(2026, 12, 2);

  test('Profile', () {
    final full = Profile(
      id: _id,
      name: 'A',
      gender: Gender.female,
      age: 30,
      heightCm: 170.5,
      weightKg: 62.5,
      goal: TrainingGoal.weightLoss,
      trainingExperience: TrainingExperience.advanced,
      createdAt: t,
      equipment: const [Equipment.pullUpBar],
    );
    roundTrip(full, (m) => m.toJson(), Profile.fromJson);
    expect(full.toJson()['goal'], 'weightLoss');
    expect(full.toJson()['trainingExperience'], 'advanced');
    expect(full.toJson()['equipment'], ['pullUpBar']);
    roundTrip(
      full.copyWith(equipment: const []),
      (m) => m.toJson(),
      Profile.fromJson,
    );
  });

  test('Exercise', () {
    roundTrip(
      const Exercise(
        id: 'bench_press',
        tracking: ExerciseTracking.weightReps,
        muscles: [MuscleGroup.chest, MuscleGroup.triceps],
        secondaryMuscles: [MuscleGroup.triceps],
        lift: StrengthLift.bench,
      ),
      (m) => m.toJson(),
      Exercise.fromJson,
    );
  });

  test('Workout nested, date-only', () {
    final w = Workout(
      id: _id,
      name: 'Push',
      date: d,
      createdAt: t,
      notes: 'n',
      exercises: const [
        WorkoutExercise(
          id: 'e1',
          exerciseId: 'bench_press',
          sets: [WorkoutSet(id: 's1', weightKg: 80, reps: 10)],
        ),
        WorkoutExercise(
          id: 'e2',
          exerciseId: 'run',
          sets: [WorkoutSet(id: 's2', distanceKm: 5.2, durationSeconds: 1500)],
        ),
      ],
    );
    expect(w.toJson()['date'], '2026-12-02');
    roundTrip(
      w.copyWith(bodyweightKg: 80.5, age: 30),
      (m) => m.toJson(),
      Workout.fromJson,
    );
    final old = w.toJson()
      ..remove('bodyweightKg')
      ..remove('age');
    expect(
      Workout.fromJson(jsonDecode(jsonEncode(old)) as Map<String, dynamic>)
          .bodyweightKg,
      isNull,
    );
    roundTrip(w, (m) => m.toJson(), Workout.fromJson);
    roundTrip(
      Workout(id: _id, name: 'x', date: d, createdAt: t, exercises: const []),
      (m) => m.toJson(),
      Workout.fromJson,
    );
    expect(
      () => Workout(
        id: _id,
        name: 'x',
        date: DateTime(2026, 12, 2, 5),
        createdAt: t,
        exercises: const [],
      ),
      throwsA(isA<AssertionError>()),
    );
  });

  test('PersonalRecord', () {
    final r = PersonalRecord(
      id: _id,
      type: RecordType.squat,
      value: 140,
      workoutId: 'w',
      achievedOn: d,
      bodyweightKg: 80,
      weightClass: WeightClass.from80to90,
      ageGroup: AgeGroup.from25to29,
      previousValue: 135,
      setId: 's',
      isEstimate: true,
    );
    roundTrip(r, (m) => m.toJson(), PersonalRecord.fromJson);
    roundTrip(
      PersonalRecord(
        id: _id,
        type: RecordType.squat,
        value: 140,
        workoutId: 'w',
        achievedOn: d,
        bodyweightKg: 80,
        weightClass: WeightClass.from80to90,
        ageGroup: AgeGroup.from25to29,
      ),
      (m) => m.toJson(),
      PersonalRecord.fromJson,
    );
  });

  test('MedalTransaction', () {
    roundTrip(
      MedalTransaction(
        id: _id,
        amount: 5,
        reason: MedalReason.workoutLogged,
        createdAt: t,
        params: const {'exercises': 3, 'x': null},
        periodKey: '2026-W49',
        workoutId: 'w',
      ),
      (m) => m.toJson(),
      MedalTransaction.fromJson,
    );
    roundTrip(
      MedalTransaction(
        id: _id,
        amount: -5,
        reason: MedalReason.reversal,
        createdAt: t,
      ),
      (m) => m.toJson(),
      MedalTransaction.fromJson,
    );
  });

  test('Character', () {
    roundTrip(
      const CharacterItem(
        id: 'shirt-iron',
        slot: CharacterSlot.shirt,
        price: 50,
      ),
      (m) => m.toJson(),
      CharacterItem.fromJson,
    );
    roundTrip(
      const UserCharacter(
        id: _id,
        equipped: {CharacterSlot.shirt: 'shirt-iron'},
        ownedItemIds: ['shirt-iron'],
      ),
      (m) => m.toJson(),
      UserCharacter.fromJson,
    );
    roundTrip(
      const UserCharacter(id: _id),
      (m) => m.toJson(),
      UserCharacter.fromJson,
    );
  });

  test('UserStats', () {
    roundTrip(
      UserStats(
        id: _id,
        strength: 1,
        cardio: 2,
        endurance: 3,
        consistency: 4,
        volume: 5,
        muscleBalance: 6,
        overall: 7,
        computedAt: t,
      ),
      (m) => m.toJson(),
      UserStats.fromJson,
    );
  });
}
