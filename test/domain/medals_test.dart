import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/data/medal_store.dart';
import 'package:horsepower/domain/calendar.dart';
import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:horsepower/domain/records.dart';
import 'package:horsepower/domain/workout.dart';

import 'helpers.dart';

Set<Award> awards(List<Workout> history) => desiredAwards(
  history,
  replayRecords(
    history,
    fallbackBodyweightKg: 80,
    fallbackAge: 30,
    asLogged: true,
  ),
);

List<int> amounts(List<Workout> history, MedalReason reason) => [
  for (final a in awards(history))
    if (a.reason == reason) a.amount,
];

var _id = 0;

/// Appends what reconciling adds, and checks a second run adds nothing.
List<MedalTransaction> reconcile(
  List<Workout> history, [
  List<MedalTransaction> ledger = const [],
]) {
  List<MedalTransaction> run(List<MedalTransaction> l) =>
      reconcileLedger(awards(history), l, () => 't${_id++}', day(12, 31));
  final result = [...ledger, ...run(ledger)];
  expect(run(result), isEmpty);
  return result;
}

Workout curl(String id, DateTime date) => workout(id, date, [
  ex('bicep_curl', [lift(10)]),
]);

Workout runs(String id, DateTime date, double km) => workout(id, date, [
  ex('running', [run(km, 600)]),
]);

void main() {
  test('+20 per workout, +10 for 3 different exercises', () {
    expect(amounts([curl('a', day(12, 1))], MedalReason.workoutLogged), [20]);
    Workout of(List<String> ids) =>
        workout('a', day(12, 1), [for (final id in ids) ex(id, [])]);
    expect(
      amounts([
        of(['squat', 'plank', 'squat']),
      ], MedalReason.multiExerciseBonus),
      isEmpty,
    );
    expect(
      amounts([
        of(['squat', 'plank', 'pull_up']),
      ], MedalReason.multiExerciseBonus),
      [10],
    );
  });

  test('workout medals count once a day, for the first workout', () {
    final sameDay = [
      for (final id in ['a', 'b', 'c'])
        workout(id, day(12, 1), [
          ex('squat', [lift(100)]),
          ex('plank', []),
          ex('pull_up', []),
        ]),
    ];
    for (final (reason, amount) in [
      (MedalReason.workoutLogged, 20),
      (MedalReason.multiExerciseBonus, 10),
      (MedalReason.personalRecordBonus, 20),
    ]) {
      expect(amounts(sameDay, reason), [amount], reason: reason.name);
    }
    // Three workouts on one day are not three training days.
    expect(amounts(sameDay, MedalReason.weeklyThreeWorkouts), isEmpty);
    expect(
      awards(sameDay.sublist(1))
          .where((a) => a.reason == MedalReason.workoutLogged)
          .single
          .workoutId,
      'b',
    );
  });

  test('a workout added to the past has to beat what was there', () {
    Workout later(Workout w, int d) => w.copyWith(createdAt: day(12, d));
    final standing = runs('a', day(12, 22), 5);
    List<int> bonus(Workout added) =>
        amounts([standing, added], MedalReason.personalRecordBonus);
    expect(bonus(later(runs('b', day(12, 8), 2), 23)), [20]);
    expect(bonus(later(runs('b', day(12, 8), 6), 23)), [20, 20]);
  });

  test('+20 for performance records only', () {
    final history = [
      curl('a', day(12, 1)),
      // Streak and weekly volume records, but no performance record.
      curl('b', day(12, 2)),
    ];
    expect(amounts(history, MedalReason.personalRecordBonus), isEmpty);
    expect(
      amounts([runs('a', day(12, 1), 2)], MedalReason.personalRecordBonus),
      [20],
    );
  });

  test('3 workouts a week: once per week, Monday to Sunday', () {
    final split = [
      curl('a', day(12, 5)),
      curl('b', day(12, 6)),
      curl('c', day(12, 7)),
    ];
    expect(amounts(split, MedalReason.weeklyThreeWorkouts), isEmpty);
    final four = [for (var d = 7; d <= 10; d++) curl('$d', day(12, d))];
    expect(amounts(four, MedalReason.weeklyThreeWorkouts), [75]);
  });

  test('all major groups in a week', () {
    final history = [
      workout('a', day(12, 7), [ex('bench_press', []), ex('pull_up', [])]),
      workout('b', day(12, 13), [ex('leg_press', [])]),
    ];
    // No core yet.
    expect(amounts(history, MedalReason.weeklyAllMuscles), isEmpty);
    history.add(workout('c', day(12, 9), [ex('plank', [])]));
    expect(amounts(history, MedalReason.weeklyAllMuscles), [100]);
  });

  test('5 km of running in a week, in total', () {
    final history = [runs('a', day(12, 7), 1.1), runs('b', day(12, 8), 2.2)];
    expect(amounts(history, MedalReason.weeklyFiveKm), isEmpty);
    expect(
      amounts([
        ...history,
        runs('c', day(12, 13), 1.7),
      ], MedalReason.weeklyFiveKm),
      [50],
    );
    expect(
      amounts([
        ...history,
        runs('c', day(12, 14), 1.7),
      ], MedalReason.weeklyFiveKm),
      isEmpty,
    );
    expect(
      amounts([
        workout('r', day(12, 7), [
          ex('cycling', [run(20, 3000)]),
        ]),
      ], MedalReason.weeklyFiveKm),
      isEmpty,
    );
  });

  test('every 7th streak day, in the week it is reached', () {
    List<Workout> streak(int n) => [
      for (var i = 0; i < n; i++) curl('$i', addDays(day(12, 3), i)),
    ];
    expect(amounts(streak(6), MedalReason.sevenDayStreak), isEmpty);
    expect(
      [
        for (final a in awards(streak(14)))
          if (a.reason == MedalReason.sevenDayStreak) a.periodKey,
      ],
      ['2026-12-07', '2026-12-14'],
    );
  });

  test('delete reversal, re-award, reconcile idempotence', () {
    final history = [for (var d = 7; d <= 9; d++) curl('$d', day(12, d))];
    final first = reconcile(history);
    expect(medalBalance(first), 3 * 20 + 75);

    final deleted = reconcile(history.sublist(0, 2), first);
    expect(deleted.sublist(0, first.length), first);
    expect(medalBalance(deleted), 2 * 20);
    final reversals = deleted.sublist(first.length);
    expect(reversals.map((t) => t.amount), unorderedEquals([-20, -75]));
    for (final t in reversals) {
      expect(t.reason, MedalReason.reversal);
      expect(t.periodKey, isNull);
      expect(t.params.keys, ['reason', 'periodKey']);
    }

    final again = reconcile(history, deleted);
    expect(medalBalance(again), medalBalance(first));
    expect(again.sublist(deleted.length).map((t) => t.reason).toSet(), {
      MedalReason.reversal,
    });
    // Original entries stay unique per reason and period.
    final keys = [
      for (final t in again)
        if (t.periodKey != null) (t.reason, t.periodKey),
    ];
    expect(keys.toSet().length, keys.length);

    // A second round trip still nets out.
    expect(medalBalance(reconcile([], again)), 0);
  });

  test('editing below a threshold reverses the weekly award', () {
    final before = reconcile([runs('a', day(12, 7), 5)]);
    final after = reconcile([runs('a', day(12, 7), 4)], before);
    final added = after.sublist(before.length).single;
    expect((added.amount, added.params['reason']), (-50, 'weeklyFiveKm'));
  });

  test('purchase', () {
    const item = CharacterItem(id: 'belt', slot: CharacterSlot.belt, price: 20);
    final ledger = reconcile([curl('a', day(12, 7))]);
    MedalTransaction buy(List<MedalTransaction> l) =>
        purchase(item, l, () => 'p', day(12, 8));
    final entry = buy(ledger);
    expect((entry.amount, entry.reason), (-20, MedalReason.shopPurchase));
    expect(entry.params, {'itemId': 'belt'});
    final spent = [...ledger, entry];
    expect(medalBalance(spent), 0);
    expect(() => buy(spent), throwsA(isA<InsufficientMedals>()));
    // Shop entries do not affect reconciliation.
    expect(reconcile([curl('a', day(12, 7))], spent), spent);
  });

  test('every medal costs the same, bigger packs add a bigger bonus', () {
    var share = 0.0;
    for (final p in MedalPack.values) {
      expect(p.price, p.medals * 11);
      expect(p.bonus / p.medals, greaterThan(share));
      share = p.bonus / p.medals;
    }
  });

  test('free medals go first, and a deleted workout spares bought ones', () {
    const item = CharacterItem(id: 'belt', slot: CharacterSlot.belt, price: 20);
    MedalTransaction bought(int amount) => MedalTransaction(
      id: 'm$amount',
      amount: amount,
      reason: MedalReason.medalPurchase,
      createdAt: day(12, 7),
    );
    MedalTransaction buy(List<MedalTransaction> l) =>
        purchase(item, l, () => 'p', day(12, 8));
    final earned = reconcile([curl('a', day(12, 7))]); // 20
    final mixed = [...earned, bought(100)];
    expect(medalSplit(mixed), (free: 20, paid: 100, owed: 0));
    final once = [...mixed, buy(mixed)];
    expect(medalSplit(once), (free: 0, paid: 100, owed: 0));
    final twice = [...once, buy(once)];
    expect(medalSplit(twice), (free: 0, paid: 80, owed: 0));

    final deleted = reconcile([], twice);
    expect(medalSplit(deleted), (free: 0, paid: 80, owed: 20));
    expect(spendableMedals(medalSplit(deleted)), 80);
    expect(medalSplit([...deleted, buy(deleted)]), (
      free: 0,
      paid: 60,
      owed: 20,
    ));
    // Earned again, it only fills the gap.
    expect(medalSplit(reconcile([curl('b', day(12, 8))], deleted)), (
      free: 0,
      paid: 80,
      owed: 0,
    ));
    // A pack arrives in full; only earned medals repay.
    final pack = [
      ...deleted,
      bought(100),
      bought(10).copyWith(id: 'bonus', reason: MedalReason.medalPackBonus),
    ];
    expect(medalSplit(pack), (free: 10, paid: 180, owed: 20));
    final again = reconcile([curl('b', day(12, 8))], pack);
    expect(medalSplit(again), (free: 10, paid: 180, owed: 0));
    // Nor does a deletion after the pack take the bonus.
    expect(medalSplit(reconcile([], again)), (free: 10, paid: 180, owed: 20));
  });
}
