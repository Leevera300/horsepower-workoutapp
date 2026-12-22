import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:horsepower/l10n/app_localizations.dart';

/// Why a ledger entry exists, translated.
String medalReasonText(AppLocalizations l, MedalTransaction t) {
  String reason(MedalReason? r) => switch (r) {
    MedalReason.workoutLogged => l.medalReasonWorkout,
    MedalReason.multiExerciseBonus => l.medalReasonExerciseBonus,
    MedalReason.personalRecordBonus => l.medalReasonPrBonus,
    MedalReason.weeklyThreeWorkouts => l.medalReasonWeeklyThree,
    MedalReason.weeklyAllMuscles => l.medalReasonWeeklyMuscles,
    MedalReason.weeklyFiveKm => l.medalReasonWeeklyFiveKm,
    MedalReason.sevenDayStreak => l.medalReasonStreak,
    MedalReason.shopPurchase => l.medalReasonUnlocked(
      _itemName(l, '${t.params['itemId']}'),
    ),
    _ => '',
  };
  return t.reason == MedalReason.reversal
      ? l.medalReasonReversal(
          reason(MedalReason.values.asNameMap()[t.params['reason']]),
        )
      : reason(t.reason);
}

String _itemName(AppLocalizations l, String id) => switch (id) {
  'shirt-iron' => l.itemIronShirt,
  'shorts-black' => l.itemBlackShorts,
  'shoes-gold' => l.itemGoldSprintShoes,
  'gloves-power' => l.itemPowerGloves,
  'belt-elite' => l.itemEliteBelt,
  'bg-arena' => l.itemArenaBackground,
  'badge-founder' => l.itemFounderBadge,
  _ => id,
};
