import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/home/sample_home_data.dart';

/// Everything the Muscle Map screen shows. Sample data for now; a repository
/// replaces [muscleMapDataProvider] later (#21).
class MuscleMapData {
  const MuscleMapData({required this.week, required this.month});

  /// Sets per muscle group (sessions for cardio); a missing group is 0.
  final Map<MuscleGroup, int> week;
  final Map<MuscleGroup, int> month;
}

const Map<MuscleGroup, int> _weekSets = {
  MuscleGroup.chest: 12,
  MuscleGroup.back: 8,
  MuscleGroup.shoulders: 9,
  MuscleGroup.biceps: 3,
  MuscleGroup.triceps: 6,
};

final muscleMapDataProvider = Provider<MuscleMapData>((ref) {
  // Home decides which groups were trained this week.
  final trained = ref.watch(homeDataProvider).trained;
  return MuscleMapData(
    week: {for (final m in trained) m: _weekSets[m] ?? 1},
    month: const {
      MuscleGroup.chest: 44,
      MuscleGroup.back: 36,
      MuscleGroup.shoulders: 32,
      MuscleGroup.biceps: 14,
      MuscleGroup.triceps: 22,
      MuscleGroup.quads: 18,
      MuscleGroup.hamstrings: 12,
      MuscleGroup.glutes: 10,
      MuscleGroup.core: 8,
      MuscleGroup.cardio: 3,
    },
  );
});
