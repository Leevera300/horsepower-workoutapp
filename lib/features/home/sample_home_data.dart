import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/user_stats.dart';

typedef Bilingual = ({String en, String ko});

/// Everything the Home screen shows. Sample data for now; a repository
/// replaces [homeDataProvider] later.
class HomeData {
  HomeData({
    required this.stats,
    required this.medals,
    required this.daysDone,
    required this.recentWorkoutName,
    required this.recentWorkoutMuscles,
    required this.trained,
    required this.missed,
  }) : assert(
         trained.length + missed.length == MuscleGroup.values.length &&
             trained.toSet().intersection(missed.toSet()).isEmpty &&
             {...trained, ...missed}.length == MuscleGroup.values.length,
         'trained and missed must partition all muscle groups',
       );

  final UserStats stats;
  final int medals;

  /// Weekday indexes done this week, 0 = Monday.
  final Set<int> daysDone;
  final Bilingual recentWorkoutName;
  final List<MuscleGroup> recentWorkoutMuscles;
  final List<MuscleGroup> trained;
  final List<MuscleGroup> missed;

  Division get division => Division.fromScore(stats.overall);
  Division? get nextDivision => division.next;

  /// Points to the next division; 0 at Legend.
  int get pointsLeft =>
      nextDivision == null ? 0 : nextDivision!.minScore - stats.overall;

  /// Progress inside the current division, 0..1 (1 at Legend).
  double get divisionProgress {
    final next = nextDivision;
    if (next == null) return 1;
    final span = next.minScore - division.minScore;
    return (stats.overall - division.minScore) / span;
  }
}

final homeDataProvider = Provider<HomeData>(
  (ref) => HomeData(
    stats: UserStats(
      id: 'sample',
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
  ),
);
