import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:horsepower/domain/enums.dart';

part 'profile.freezed.dart';
part 'profile.g.dart';

@freezed
abstract class Profile with _$Profile {
  const factory Profile({
    required String id,
    required String name,
    required Gender gender,
    required int age,
    required double heightCm,
    required double weightKg,
    required TrainingGoal goal,
    required TrainingExperience trainingExperience,
    required DateTime createdAt,
    @Default(<Equipment>[]) List<Equipment> equipment,
  }) = _Profile;
  const Profile._();

  factory Profile.fromJson(Map<String, dynamic> json) =>
      _$ProfileFromJson(json);

  WeightClass get weightClass => WeightClass.fromKg(weightKg);
  AgeGroup get ageGroup => AgeGroup.fromAge(age);
}
