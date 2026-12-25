import 'package:horsepower/domain/date_only.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:horsepower/domain/medals.dart';

// Extra medals for watching an ad, or at once for Pro. Like all medals they
// buy looks only: stats, records and rankings never read the ledger.

const int adBonusAmount = 5;
const int adBonusesPerDay = 3;

/// Which days the entries count for: the device's calendar date when claimed.
String _dayKey(DateTime today) => const DateOnlyConverter().toJson(today);

int _bonusesTaken(List<MedalTransaction> ledger, DateTime today) => ledger
    .where(
      (t) =>
          t.reason == MedalReason.adBonus &&
          t.periodKey!.startsWith(_dayKey(today)),
    )
    .length;

int adBonusesLeft(List<MedalTransaction> ledger, DateTime today) =>
    adBonusesPerDay - _bonusesTaken(ledger, today);

/// Today's next bonus, or null when all are taken.
MedalTransaction? adBonus(
  List<MedalTransaction> ledger,
  DateTime today,
  String Function() newId,
  DateTime now,
) {
  if (adBonusesLeft(ledger, today) <= 0) return null;
  return MedalTransaction(
    id: newId(),
    amount: adBonusAmount,
    reason: MedalReason.adBonus,
    createdAt: now,
    periodKey: '${_dayKey(today)}#${_bonusesTaken(ledger, today) + 1}',
  );
}

/// The medals doubling [workoutId] brought, net of corrections.
int doubledMedals(List<MedalTransaction> ledger, String workoutId) =>
    heldAwards(ledger)[(MedalReason.workoutDouble, workoutId)]?.net ?? 0;

/// What doubling [workoutId] would bring: its own medals, not the weekly
/// awards. Zero once a workout was doubled today, or this one ever.
int doubleOffer(
  List<MedalTransaction> ledger,
  String workoutId,
  DateTime today,
) {
  final held = heldAwards(ledger);
  final usedToday = ledger.any(
    (t) =>
        t.reason == MedalReason.workoutDouble &&
        t.params['day'] == _dayKey(today) &&
        // Taken back with its workout, it does not count.
        held[(t.reason, t.periodKey!)]!.net > 0,
  );
  if (usedToday || held.containsKey((MedalReason.workoutDouble, workoutId))) {
    return 0;
  }
  return held.entries
      .where((e) => e.value.workoutId == workoutId)
      .fold(0, (sum, e) => sum + e.value.net);
}

/// The entry doubling [workoutId], or null when [doubleOffer] is zero.
MedalTransaction? workoutDouble(
  List<MedalTransaction> ledger,
  String workoutId,
  DateTime today,
  String Function() newId,
  DateTime now,
) {
  final amount = doubleOffer(ledger, workoutId, today);
  if (amount <= 0) return null;
  return MedalTransaction(
    id: newId(),
    amount: amount,
    reason: MedalReason.workoutDouble,
    createdAt: now,
    params: {'day': _dayKey(today)},
    periodKey: workoutId,
    workoutId: workoutId,
  );
}
