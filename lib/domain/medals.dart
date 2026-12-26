import 'dart:math' as math;

import 'package:horsepower/domain/calendar.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:horsepower/domain/personal_record.dart';
import 'package:horsepower/domain/records.dart' show distanceTolerance;
import 'package:horsepower/domain/workout.dart';

/// A medal award the history deserves. `periodKey` is the workout id for
/// workout awards and the week key for weekly ones.
typedef Award = ({
  MedalReason reason,
  String periodKey,
  String? workoutId,
  int amount,
});

class InsufficientMedals implements Exception {
  const InsufficientMedals({required this.balance, required this.price});

  final int balance;
  final int price;

  @override
  String toString() => 'InsufficientMedals(balance: $balance, price: $price)';
}

/// These grow with nearly every workout, so they earn no bonus.
const Set<RecordType> _noBonusRecords = {
  RecordType.mostWeeklyDistance,
  RecordType.longestStreak,
  RecordType.mostWeeklyVolume,
};

/// [recordEvents] are the ones as logged: a workout added to the past earns a
/// bonus only if it also beats everything saved before it.
Set<Award> desiredAwards(
  List<Workout> workouts,
  List<PersonalRecord> recordEvents,
) {
  final awards = <Award>{};
  final withRecord = {
    for (final r in recordEvents)
      if (!_noBonusRecords.contains(r.type)) r.workoutId,
  };
  final ordered = [...workouts]
    ..sort((a, b) {
      var c = a.date.compareTo(b.date);
      if (c == 0) c = a.createdAt.compareTo(b.createdAt);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  final weeks = <String, List<Workout>>{};
  final given = <(MedalReason, DateTime)>{};
  for (final w in ordered) {
    // Once a day each, for the first workout that earns it: splitting a
    // session into many pays nothing extra.
    void award(MedalReason reason, int amount) {
      if (!given.add((reason, w.date))) return;
      awards.add((
        reason: reason,
        periodKey: w.id,
        workoutId: w.id,
        amount: amount,
      ));
    }

    award(MedalReason.workoutLogged, 20);
    if ({for (final e in w.exercises) e.exerciseId}.length >= 3) {
      award(MedalReason.multiExerciseBonus, 10);
    }
    if (withRecord.contains(w.id)) award(MedalReason.personalRecordBonus, 20);
    (weeks[weekKey(w.date)] ??= []).add(w);
  }

  void weekly(MedalReason reason, String week, int amount) => awards.add((
    reason: reason,
    periodKey: week,
    workoutId: null,
    amount: amount,
  ));
  for (final MapEntry(key: week, value: list) in weeks.entries) {
    if ({for (final w in list) w.date}.length >= 3) {
      weekly(MedalReason.weeklyThreeWorkouts, week, 75);
    }
    if (_allMajorGroups(detectMuscles(list.expand((w) => w.exercises)))) {
      weekly(MedalReason.weeklyAllMuscles, week, 100);
    }
    var km = 0.0;
    for (final w in list) {
      for (final e in w.exercises) {
        if (e.exerciseId != 'running') continue;
        for (final s in e.sets) {
          final d = s.distanceKm ?? 0;
          if (d.isFinite && d > 0) km += d;
        }
      }
    }
    if (km >= 5 * distanceTolerance) weekly(MedalReason.weeklyFiveKm, week, 50);
  }

  final days = {for (final w in workouts) w.date}.toList()..sort();
  var streak = 0;
  for (var i = 0; i < days.length; i++) {
    streak = i > 0 && days[i] == addDays(days[i - 1], 1) ? streak + 1 : 1;
    if (streak % 7 == 0) {
      weekly(MedalReason.sevenDayStreak, weekKey(days[i]), 100);
    }
  }
  return awards;
}

bool _allMajorGroups(Set<MuscleGroup> trained) => const [
  [MuscleGroup.chest],
  [MuscleGroup.back],
  [MuscleGroup.shoulders],
  [MuscleGroup.core],
  [MuscleGroup.biceps, MuscleGroup.triceps],
  [MuscleGroup.quads, MuscleGroup.hamstrings, MuscleGroup.glutes],
].every((group) => group.any(trained.contains));

/// What [ledger] holds for each award, corrections included. Purchases, bought
/// medals and ad bonuses are not awards: no workout can change them.
Map<(MedalReason, String), ({int net, String? workoutId})> heldAwards(
  List<MedalTransaction> ledger,
) {
  final held = <(MedalReason, String), ({int net, String? workoutId})>{};
  for (final t in ledger) {
    if (t.reason == MedalReason.shopPurchase ||
        t.reason == MedalReason.medalPurchase ||
        t.reason == MedalReason.medalPackBonus ||
        t.reason == MedalReason.adBonus) {
      continue;
    }
    final isReversal = t.reason == MedalReason.reversal;
    final reason = isReversal
        ? MedalReason.values.asNameMap()[t.params['reason']]
        : t.reason;
    final period = isReversal ? t.params['periodKey'] as String? : t.periodKey;
    if (reason == null || period == null) continue;
    final old = held[(reason, period)];
    held[(reason, period)] = (
      net: (old?.net ?? 0) + t.amount,
      workoutId: t.workoutId ?? old?.workoutId,
    );
  }
  return held;
}

/// The entries to append so [ledger] matches [desired]. An award's first entry
/// carries its reason; every later change to it is a reversal entry with the
/// difference.
List<MedalTransaction> reconcileLedger(
  Set<Award> desired,
  List<MedalTransaction> ledger,
  String Function() newId,
  DateTime now,
) {
  final held = heldAwards(ledger);
  // A doubled workout stays worth twice what it earns now. One that fell to
  // nothing gave its day's double back, so it returns only if no other workout
  // took that.
  int doubled(MedalTransaction t) => held[(t.reason, t.periodKey!)]!.net;
  final given = [
    for (final t in ledger)
      if (t.reason == MedalReason.workoutDouble) t,
  ];
  final daysTaken = {
    for (final t in given)
      if (doubled(t) > 0) t.params['day'],
  };
  final doubles = <Award>{};
  for (final t in given) {
    final earned = desired
        .where((a) => a.workoutId == t.periodKey)
        .fold(0, (sum, a) => sum + a.amount);
    final returns =
        doubled(t) > 0 || (earned > 0 && daysTaken.add(t.params['day']));
    doubles.add((
      reason: t.reason,
      periodKey: t.periodKey!,
      workoutId: t.periodKey,
      amount: returns ? earned : 0,
    ));
  }

  MedalTransaction reversal(
    MedalReason reason,
    String period,
    String? workoutId,
    int delta,
  ) => MedalTransaction(
    id: newId(),
    amount: delta,
    reason: MedalReason.reversal,
    createdAt: now,
    params: {'reason': reason.name, 'periodKey': period},
    workoutId: workoutId,
  );

  final entries = <MedalTransaction>[];
  final wanted = <(MedalReason, String)>{};
  for (final a in desired.followedBy(doubles)) {
    wanted.add((a.reason, a.periodKey));
    final old = held[(a.reason, a.periodKey)];
    if (old == null) {
      entries.add(
        MedalTransaction(
          id: newId(),
          amount: a.amount,
          reason: a.reason,
          createdAt: now,
          periodKey: a.periodKey,
          workoutId: a.workoutId,
        ),
      );
    } else if (old.net != a.amount) {
      entries.add(
        reversal(a.reason, a.periodKey, a.workoutId, a.amount - old.net),
      );
    }
  }
  for (final MapEntry(:key, value: old) in held.entries) {
    if (old.net != 0 && !wanted.contains(key)) {
      entries.add(reversal(key.$1, key.$2, old.workoutId, -old.net));
    }
  }
  return entries;
}

int medalBalance(Iterable<MedalTransaction> ledger) =>
    ledger.fold(0, (sum, t) => sum + t.amount);

/// The medals left by where they came from. `owed` is what was spent from a
/// workout that is now deleted: only earned medals repay it, never bought ones
/// or the bonus that came with them.
typedef MedalSplit = ({int free, int paid, int owed});

/// [ledger] is oldest first.
MedalSplit medalSplit(Iterable<MedalTransaction> ledger) {
  var earned = 0; // Below zero is owed.
  var bonus = 0;
  var paid = 0;
  for (final t in ledger) {
    if (t.reason == MedalReason.medalPurchase) {
      paid += t.amount;
    } else if (t.reason == MedalReason.medalPackBonus) {
      bonus += t.amount;
    } else if (t.reason == MedalReason.shopPurchase) {
      paid -= paidPart(t);
      // Earned medals go first, then the bonus.
      final spent = -t.amount - paidPart(t);
      final int left = math.max(0, earned);
      final int fromBonus = math.min(math.max(0, spent - left), bonus);
      bonus -= fromBonus;
      earned -= spent - fromBonus;
    } else {
      earned += t.amount;
    }
  }
  return (
    free: math.max(0, earned) + bonus,
    paid: paid,
    owed: math.max(0, -earned),
  );
}

/// How many bought medals a shop purchase took.
int paidPart(MedalTransaction t) => t.params['paid'] as int? ?? 0;

/// The medals there are to spend.
int spendableMedals(MedalSplit split) => split.free + split.paid;

/// The ledger entry buying [item], with free medals first; throws
/// [InsufficientMedals].
MedalTransaction purchase(
  CharacterItem item,
  List<MedalTransaction> ledger,
  String Function() newId,
  DateTime now,
) {
  final split = medalSplit(ledger);
  final balance = spendableMedals(split);
  if (balance < item.price) {
    throw InsufficientMedals(balance: balance, price: item.price);
  }
  final paid = item.price - split.free;
  return MedalTransaction(
    id: newId(),
    amount: -item.price,
    reason: MedalReason.shopPurchase,
    createdAt: now,
    params: {'itemId': item.id, if (paid > 0) 'paid': paid},
  );
}
