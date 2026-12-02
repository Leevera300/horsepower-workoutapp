import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:horsepower/domain/enums.dart';

part 'medal_transaction.freezed.dart';
part 'medal_transaction.g.dart';

@freezed
abstract class MedalTransaction with _$MedalTransaction {
  const factory MedalTransaction({
    required String id,
    required int amount,
    required MedalReason reason,
    required DateTime createdAt,
    @Default(<String, Object?>{}) Map<String, Object?> params,
    String? periodKey,
    String? workoutId,
  }) = _MedalTransaction;

  factory MedalTransaction.fromJson(Map<String, dynamic> json) =>
      _$MedalTransactionFromJson(json);
}
