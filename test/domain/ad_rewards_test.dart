import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/data/ad_reward_service.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/record_repository.dart';
import 'package:horsepower/data/workout_service.dart';
import 'package:horsepower/domain/ad_rewards.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medals.dart';

import '../data/test_database.dart';
import 'helpers.dart';

void main() {
  late AppDatabase db;
  late LedgerRepository ledger;
  late WorkoutService workouts;
  late AdRewardService rewards;
  late DateTime now;
  setUp(() {
    db = memoryDatabase();
    now = DateTime(2026, 12, 22, 12);
    ledger = LedgerRepository(db);
    workouts = WorkoutService(db, () => now);
    rewards = AdRewardService(db, ledger, () => now);
  });
  tearDown(() => db.close());

  Future<int> balance() async => medalBalance(await ledger.load());

  /// 20 for the workout; the first bench is also a record, +20.
  Future<void> bench(String id, int day, {double kg = 80}) => workouts.save(
    workout(id, DateTime.utc(2026, 12, day), [
      ex('bench_press', [lift(kg)]),
    ]),
  );

  test('three bonuses a day, again the next day', () async {
    expect(
      [for (var i = 0; i < 4; i++) await rewards.claimBonus()],
      [5, 5, 5, 0],
    );
    expect(await balance(), 15);
    now = DateTime(2026, 12, 23, 0, 1);
    expect(await rewards.claimBonus(), 5);
  });

  test('two bonuses claimed at once are two entries', () async {
    await Future.wait([for (var i = 0; i < 5; i++) rewards.claimBonus()]);
    expect(await balance(), 15);
  });

  test('doubles the medals of one workout a day', () async {
    await bench('a', 21);
    await bench('b', 22, kg: 90);
    expect(await balance(), 80);
    expect(await rewards.claimDouble('a'), 40);
    expect(await rewards.claimDouble('a'), 0);
    expect(await rewards.claimDouble('b'), 0);
    now = DateTime(2026, 12, 23, 12);
    expect(await rewards.claimDouble('a'), 0, reason: 'only once ever');
    expect(await rewards.claimDouble('b'), 40);
    expect(await balance(), 160);
  });

  test('weekly awards are not doubled', () async {
    for (final d in [21, 22, 23]) {
      await bench('w$d', d);
    }
    final held = await ledger.load();
    expect(
      held.map((t) => t.reason),
      contains(MedalReason.weeklyThreeWorkouts),
    );
    expect(doubleOffer(held, 'w23', DateTime.utc(2026, 12, 23)), 20);
  });

  test('a workout without medals has nothing to double', () async {
    await bench('a', 22);
    await bench('b', 22);
    expect(await rewards.claimDouble('b'), 0);
    expect(await rewards.claimDouble('missing'), 0);
  });

  test('deleting a doubled workout takes the bonus back', () async {
    await bench('a', 22);
    await rewards.claimDouble('a');
    await rewards.claimBonus();
    expect(await workouts.medalsLostByDelete('a'), 80);
    await workouts.delete('a');
    expect(await balance(), 5, reason: 'the daily bonus stays');
    // Nothing gained, so today's double is still open.
    await bench('b', 22);
    expect(await rewards.claimDouble('b'), 40);
  });

  test('an edit keeps the double at twice the medals', () async {
    await bench('a', 21);
    await bench('b', 22, kg: 90);
    await rewards.claimDouble('b');
    expect(await balance(), 120);
    // No longer a record: 20 less, twice.
    await bench('b', 22, kg: 70);
    expect(await balance(), 80);
    await bench('b', 22, kg: 90);
    expect(await balance(), 120);
  });

  test('ad medals change no stat, record or division', () async {
    await bench('a', 21);
    final before = await workouts.save(
      workout('b', DateTime.utc(2026, 12, 22), [
        ex('squat', [lift(100)]),
      ]),
    );
    final records = await RecordRepository(db).watch().first;
    await rewards.claimDouble('b');
    await rewards.claimBonus();
    final after = await workouts.save(before.workout);
    expect(after.after.overall, before.after.overall);
    expect(after.after.strength, before.after.strength);
    expect(after.after.consistency, before.after.consistency);
    expect(after.after.volume, before.after.volume);
    expect(after.divisionAfter, before.divisionAfter);
    expect(await RecordRepository(db).watch().first, records);
  });

  test('moving workouts between days brings no second double', () async {
    await bench('c', 20, kg: 100);
    await bench('a', 22, kg: 90);
    await bench('b', 22);
    expect(await rewards.claimDouble('a'), 20);
    // Second on its new day, so it earns nothing and b does.
    await bench('a', 20, kg: 90);
    expect(await rewards.claimDouble('b'), 20);
    await bench('a', 21, kg: 90);
    expect(doubledMedals(await ledger.load(), 'a'), 0);
    expect(await balance(), 100);
    // Once b is gone, a may have its double again.
    await workouts.delete('b');
    await bench('a', 21, kg: 90);
    expect(doubledMedals(await ledger.load(), 'a'), 20);
  });
}
