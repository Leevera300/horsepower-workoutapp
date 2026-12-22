import 'package:flutter_riverpod/misc.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/data/character_repository.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/user_stats.dart';
import 'package:horsepower/features/home/home_data.dart';

/// The mockup's numbers, with "today" fixed so the labels do not move.
final List<Override> homeFixture = [
  clockProvider.overrideWithValue(() => DateTime(2026, 12, 3, 12)),
  homeDataProvider.overrideWithValue(
    HomeData(
      stats: UserStats(
        id: 't',
        strength: 86,
        cardio: 61,
        endurance: 54,
        consistency: 72,
        volume: 48,
        muscleBalance: 39,
        overall: 66,
        computedAt: DateTime(2026),
      ),
      medals: 1240,
      daysDone: const {0, 1, 2, 3},
      recentWorkoutName: (en: 'Push Day', ko: '푸시 데이'),
      recentWorkoutMuscles: const [
        MuscleGroup.chest,
        MuscleGroup.shoulders,
        MuscleGroup.triceps,
      ],
      trained: const [
        MuscleGroup.chest,
        MuscleGroup.back,
        MuscleGroup.shoulders,
        MuscleGroup.biceps,
        MuscleGroup.triceps,
      ],
      missed: const [
        MuscleGroup.quads,
        MuscleGroup.hamstrings,
        MuscleGroup.glutes,
        MuscleGroup.calves,
        MuscleGroup.core,
        MuscleGroup.cardio,
      ],
      recentWorkoutId: 'w1',
      recentWorkoutDate: DateTime.utc(2026, 12, 3),
      recentVolumeKg: 4200,
    ),
  ),
  // The stored data has arrived: nothing here needs a database.
  profileProvider.overrideWith((ref) => Stream.value(null)),
  workoutsProvider.overrideWith((ref) => Stream.value(const [])),
  ledgerProvider.overrideWith((ref) => Stream.value(const [])),
  userCharacterProvider.overrideWith(
    (ref) => Stream.value(const UserCharacter(id: 'local')),
  ),
];
