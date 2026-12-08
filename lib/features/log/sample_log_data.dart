import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/home/sample_home_data.dart';

/// Everything the Log screen shows. Sample data for now; a repository
/// replaces [logDataProvider] later.
class LogData {
  const LogData({
    required this.date,
    required this.workoutName,
    required this.notes,
    required this.exerciseName,
    required this.muscles,
    required this.sets,
    required this.runDistanceKm,
    required this.runDuration,
    required this.runPace,
  });

  final DateTime date;
  final Bilingual workoutName;
  final Bilingual notes;
  final Bilingual exerciseName;
  final List<MuscleGroup> muscles;
  final List<({double kg, int reps, bool done})> sets;
  final double runDistanceKm;
  final Duration runDuration;

  /// Per km.
  final Duration runPace;
}

/// Sample data; a repository replaces this later.
final logDataProvider = Provider<LogData>(
  (ref) => LogData(
    date: DateTime(2026, 11, 9),
    workoutName: (en: 'Push Day', ko: '푸시 데이'),
    notes: (
      en: 'Felt strong today. Slight shoulder stiffness.',
      ko: '오늘 컨디션 좋음. 어깨가 약간 뻐근함.',
    ),
    exerciseName: (en: 'Bench Press', ko: '벤치 프레스'),
    muscles: [MuscleGroup.chest, MuscleGroup.shoulders, MuscleGroup.triceps],
    sets: [
      (kg: 80, reps: 10, done: true),
      (kg: 85, reps: 8, done: true),
      (kg: 90, reps: 5, done: true),
    ],
    runDistanceKm: 5,
    runDuration: const Duration(minutes: 30),
    runPace: const Duration(minutes: 6),
  ),
);
