import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:horsepower/domain/enums.dart';

part 'exercise.freezed.dart';
part 'exercise.g.dart';

@freezed
abstract class Exercise with _$Exercise {
  const factory Exercise({
    required String id,
    required ExerciseTracking tracking,
    required List<MuscleGroup> muscles,
    // Subset of muscles; the rest are primary.
    @Default(<MuscleGroup>[]) List<MuscleGroup> secondaryMuscles,
    @Default(ExerciseCategory.push) ExerciseCategory category,
    StrengthLift? lift,
  }) = _Exercise;

  factory Exercise.fromJson(Map<String, dynamic> json) =>
      _$ExerciseFromJson(json);
}
