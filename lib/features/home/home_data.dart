import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/calendar.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/stats/formulas.dart';
import 'package:horsepower/domain/user_stats.dart';
import 'package:horsepower/domain/workout.dart';

typedef Bilingual = ({String en, String ko});

/// Everything the Home screen shows.
class HomeData {
  HomeData({
    required this.stats,
    required this.medals,
    required this.daysDone,
    required this.recentWorkoutName,
    required this.recentWorkoutMuscles,
    required this.trained,
    required this.missed,
    this.recentWorkoutId,
    this.recentWorkoutDate,
    this.recentVolumeKg = 0,
    this.recentDistanceKm = 0,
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

  /// Null before the first workout.
  final String? recentWorkoutId;
  final DateTime? recentWorkoutDate;
  final double recentVolumeKg;
  final double recentDistanceKm;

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

final homeDataProvider = Provider<HomeData>((ref) {
  final workouts = ref.watch(workoutsProvider).value ?? const <Workout>[];
  final today = ref.watch(todayProvider);
  final trained = ref.watch(trainedThisWeekProvider);
  // Newest first; a workout dated ahead is not "recent" yet, except tomorrow's
  // after flying west. Then the one saved last is.
  final past = workouts.where((w) => !w.date.isAfter(addDays(today, 1)));
  final newest = past.firstOrNull;
  final recent = newest == null || !newest.date.isAfter(today)
      ? newest
      : past
            .where((w) => !w.date.isBefore(today))
            .reduce((a, b) => b.createdAt.isAfter(a.createdAt) ? b : a);
  final name = recent?.name ?? '';
  var distance = 0.0;
  for (final e in recent?.exercises ?? const <WorkoutExercise>[]) {
    for (final s in e.sets) {
      distance += s.distanceKm ?? 0;
    }
  }
  return HomeData(
    stats: ref.watch(statsProvider),
    medals: ref.watch(medalBalanceProvider),
    daysDone: {
      for (final w in workoutsInWeek(workouts, today)) w.date.weekday - 1,
    },
    recentWorkoutName: (en: name, ko: name),
    recentWorkoutMuscles: [...detectMuscles(recent?.exercises ?? const [])],
    trained: [
      for (final m in MuscleGroup.values)
        if (trained.contains(m)) m,
    ],
    missed: [
      for (final m in MuscleGroup.values)
        if (!trained.contains(m)) m,
    ],
    recentWorkoutId: recent?.id,
    recentWorkoutDate: recent?.date,
    recentVolumeKg: recent == null ? 0 : calculateWorkoutVolume(recent),
    recentDistanceKm: distance,
  );
});
