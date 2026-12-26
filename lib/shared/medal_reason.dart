import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/item_name.dart';

/// The translated line for a ledger entry.
String medalReasonText(AppLocalizations l, MedalTransaction t) {
  if (t.reason != MedalReason.reversal) {
    return _reason(l, t.reason, t.params);
  }
  final corrected = MedalReason.values.asNameMap()[t.params['reason']];
  final reason = corrected == null ? l.medals : _reason(l, corrected, t.params);
  // A positive one is an award earned again.
  return t.amount > 0 ? reason : l.medalReasonCorrection(reason);
}

String _reason(
  AppLocalizations l,
  MedalReason reason,
  Map<String, Object?> params,
) => switch (reason) {
  MedalReason.workoutLogged => l.medalReasonWorkout,
  MedalReason.multiExerciseBonus => l.medalReasonExerciseBonus,
  MedalReason.personalRecordBonus => l.medalReasonPrBonus,
  MedalReason.weeklyThreeWorkouts => l.medalReasonThreeWorkouts,
  MedalReason.weeklyAllMuscles => l.medalReasonAllMuscles,
  MedalReason.weeklyFiveKm => l.medalReasonFiveKm,
  MedalReason.sevenDayStreak => l.medalReasonStreak,
  MedalReason.workoutDouble => l.medalReasonDouble,
  MedalReason.adBonus => l.medalReasonAdBonus,
  MedalReason.medalPurchase =>
    params['kept'] == true ? l.medalReasonKept : l.medalReasonBought,
  MedalReason.medalPackBonus => l.medalReasonPackBonus,
  MedalReason.shopPurchase => l.medalReasonUnlocked(
    itemName(l, params['itemId'] as String? ?? ''),
  ),
  // A reversal never corrects a reversal.
  MedalReason.reversal => l.medals,
};
