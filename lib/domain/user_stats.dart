import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_stats.freezed.dart';
part 'user_stats.g.dart';

@freezed
abstract class UserStats with _$UserStats {
  const factory UserStats({
    required String id,
    required int strength,
    required int cardio,
    required int endurance,
    required int consistency,
    required int volume,
    required int muscleBalance,
    required int overall,
    required DateTime computedAt,
  }) = _UserStats;

  factory UserStats.fromJson(Map<String, dynamic> json) =>
      _$UserStatsFromJson(json);
}
