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

    /// How much of the body a repetition without added weight moves. Null when
    /// the exercise needs a weight.
    double? bodyweightShare,

    /// Any one of these is enough; empty when none is needed.
    @Default(<Equipment>[]) List<Equipment> equipment,

    /// Set for the user's own exercises; the catalog's are translated.
    String? customName,

    /// Deleted by the user: old workouts show it, the picker does not.
    @Default(false) bool hidden,
  }) = _Exercise;

  factory Exercise.fromJson(Map<String, dynamic> json) =>
      _$ExerciseFromJson(json);
}
