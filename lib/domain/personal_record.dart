import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:horsepower/domain/date_only.dart';
import 'package:horsepower/domain/enums.dart';

part 'personal_record.freezed.dart';
part 'personal_record.g.dart';

@freezed
abstract class PersonalRecord with _$PersonalRecord {
  const factory PersonalRecord({
    required String id,
    required RecordType type,
    required double value,
    required String workoutId,
    @DateOnlyConverter() required DateTime achievedOn,
    required double bodyweightKg,
    required WeightClass weightClass,
    required AgeGroup ageGroup,
    double? previousValue,
    String? setId,
    @Default(false) bool isEstimate,
  }) = _PersonalRecord;

  factory PersonalRecord.fromJson(Map<String, dynamic> json) =>
      _$PersonalRecordFromJson(json);
}
