import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/pro_membership.dart';

import '../prefs.dart';

void main() {
  late DateTime now;

  Future<ProviderContainer> open([Map<String, Object> saved = const {}]) async {
    final c = ProviderContainer(
      overrides: [
        await prefsOverride(saved),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() => now = DateTime(2026, 12, 3, 12));

  test('a new user is on the free plan', () async {
    final c = await open();
    expect(c.read(isProProvider), isFalse);
    expect(c.read(proMembershipProvider), isNull);
  });

  test('subscribing gives Pro at once, and it renews by itself', () async {
    final c = await open();
    final pro = c.read(proMembershipProvider.notifier);
    await pro.subscribe(ProPlan.monthly);
    expect(c.read(isProProvider), isTrue);
    expect(c.read(proMembershipProvider)!.until, DateTime.utc(2027, 1, 3));

    now = DateTime(2027, 1, 3, 9);
    c.invalidate(todayProvider);
    expect(c.read(isProProvider), isTrue);
    expect(c.read(proMembershipProvider)!.until, DateTime.utc(2027, 2, 3));
  });

  test('cancelling keeps Pro until the paid time is over', () async {
    final c = await open();
    final pro = c.read(proMembershipProvider.notifier);
    await pro.subscribe(ProPlan.yearly);
    await pro.cancel();
    final m = c.read(proMembershipProvider)!;
    expect((m.plan, m.cancelled), (ProPlan.yearly, true));
    expect(m.until, DateTime.utc(2027, 12, 3));

    now = DateTime(2027, 12, 2, 23);
    c.invalidate(todayProvider);
    expect(c.read(isProProvider), isTrue);
    now = DateTime(2027, 12, 3);
    c.invalidate(todayProvider);
    expect(c.read(isProProvider), isFalse);

    // Nothing is left to take back.
    await pro.resume();
    expect(c.read(isProProvider), isFalse);
    await pro.subscribe(ProPlan.monthly);
    expect(c.read(proMembershipProvider)!.until, DateTime.utc(2028, 1, 3));
  });

  test('a cancelled plan can be resumed or ended at once', () async {
    final c = await open();
    final pro = c.read(proMembershipProvider.notifier);
    await pro.subscribe(ProPlan.monthly);
    await pro.cancel();
    await pro.resume();
    expect(c.read(proMembershipProvider)!.cancelled, isFalse);
    await pro.endNow();
    expect(c.read(isProProvider), isFalse);
    await pro.cancel();
    expect(c.read(isProProvider), isFalse);
  });

  test('a switch waits for the end of the paid time', () async {
    final c = await open();
    final pro = c.read(proMembershipProvider.notifier);
    await pro.subscribe(ProPlan.monthly);
    await pro.switchTo(ProPlan.yearly);
    var m = c.read(proMembershipProvider)!;
    expect(
      (m.plan, m.next, m.cancelled),
      (ProPlan.monthly, ProPlan.yearly, false),
    );
    expect(m.until, DateTime.utc(2027, 1, 3));

    // It can be taken back.
    await pro.resume();
    expect(c.read(proMembershipProvider)!.next, isNull);

    await pro.switchTo(ProPlan.yearly);
    now = DateTime(2027, 1, 3, 9);
    c.invalidate(todayProvider);
    m = c.read(proMembershipProvider)!;
    expect((m.plan, m.next), (ProPlan.yearly, null));
    expect(m.until, DateTime.utc(2028, 1, 3));

    // Cancelling and switching back count from the new plan.
    await pro.cancel();
    m = c.read(proMembershipProvider)!;
    expect((m.plan, m.cancelled), (ProPlan.yearly, true));
    expect(m.until, DateTime.utc(2028, 1, 3));
    await pro.resume();
    await pro.switchTo(ProPlan.monthly);
    now = DateTime(2028, 2, 10);
    c.invalidate(todayProvider);
    m = c.read(proMembershipProvider)!;
    expect(m.plan, ProPlan.monthly);
    expect(m.until, DateTime.utc(2028, 3, 3));
  });

  test('cancelling drops a waiting switch', () async {
    final c = await open();
    final pro = c.read(proMembershipProvider.notifier);
    await pro.subscribe(ProPlan.monthly);
    await pro.switchTo(ProPlan.yearly);
    await pro.cancel();
    final m = c.read(proMembershipProvider)!;
    expect((m.cancelled, m.next), (true, null));
    now = DateTime(2027, 1, 3);
    c.invalidate(todayProvider);
    expect(c.read(isProProvider), isFalse);
  });

  test('the plan survives a restart', () async {
    final c = await open({
      'proMembership': ['yearly', '2026-12-01T00:00:00.000Z'],
    });
    expect(c.read(isProProvider), isTrue);
    expect(c.read(proMembershipProvider)!.until, DateTime.utc(2027, 12));
  });

  test('renewals keep to the day of the month', () {
    final jan31 = DateTime.utc(2027, 1, 31);
    DateTime next(DateTime today) => nextRenewal(ProPlan.monthly, jan31, today);
    expect(next(jan31), DateTime.utc(2027, 2, 28));
    expect(next(DateTime.utc(2027, 2, 28)), DateTime.utc(2027, 3, 31));
    expect(
      nextRenewal(
        ProPlan.yearly,
        DateTime.utc(2028, 2, 29),
        DateTime.utc(2028, 3),
      ),
      DateTime.utc(2029, 2, 28),
    );
  });
}
