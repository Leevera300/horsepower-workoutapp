import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/calendar.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/muscle_sets.dart';

/// Everything the Muscle Map screen shows.
class MuscleMapData {
  const MuscleMapData({required this.week, required this.month});

  /// A missing group is untrained.
  final Map<MuscleGroup, SetCount> week;
  final Map<MuscleGroup, SetCount> month;
}

/// This calendar week and month.
final muscleMapDataProvider = Provider<MuscleMapData>((ref) {
  final workouts = ref.watch(workoutsProvider).value ?? const [];
  final today = ref.watch(trainingDayProvider);
  return MuscleMapData(
    week: muscleSetCounts(workoutsInWeek(workouts, today)),
    month: muscleSetCounts(workoutsInMonth(workouts, today)),
  );
});
