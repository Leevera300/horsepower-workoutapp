import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/data/derived.dart';

/// Whether the user is Pro now. The one thing other features read. Coins and
/// Pro are for looks and comfort: never read this for stats, records or
/// rankings.
final isProProvider = Provider<bool>(
  (ref) => ref.watch(proMembershipProvider) != null,
);

/// Prices in won. Michael has not confirmed them yet.
enum ProPlan {
  monthly(3900),
  yearly(29000);

  ProPlan(this.price);

  final int price;
}

/// A running membership. On `until` it renews, as `next` when the user
/// switched plans, or ends when `cancelled`.
typedef ProMembership = ({
  ProPlan plan,
  DateTime until,
  bool cancelled,
  ProPlan? next,
});

/// The running membership, or null on the free plan.
///
/// Test purchases for now: nothing is charged, and the plan is kept on this
/// device. Later (#36): the store's answer takes the place of the preferences.
final proMembershipProvider =
    NotifierProvider<ProMembershipNotifier, ProMembership?>(
      ProMembershipNotifier.new,
    );

class ProMembershipNotifier extends Notifier<ProMembership?> {
  /// The plan, its first day, the day it ends once cancelled or switched, and
  /// the plan it switches to.
  static const _key = 'proMembership';

  @override
  ProMembership? build() {
    final today = ref.watch(todayProvider);
    ref.watch(sharedPreferencesProvider);
    final saved = _current(today);
    if (saved == null) return null;
    final plan = ProPlan.values.byName(saved[0]);
    if (saved.length > 2) {
      final end = DateTime.parse(saved[2]);
      final next = saved.length == 4 ? ProPlan.values.byName(saved[3]) : null;
      return today.isBefore(end)
          ? (plan: plan, until: end, cancelled: next == null, next: next)
          : null;
    }
    return (
      plan: plan,
      until: nextRenewal(plan, DateTime.parse(saved[1]), today),
      cancelled: false,
      next: null,
    );
  }

  Future<void> subscribe(ProPlan plan) =>
      _save([plan.name, ref.read(todayProvider).toIso8601String()]);

  /// Stays Pro for the time already paid.
  Future<void> cancel() async {
    final until = state?.until;
    if (until == null) return;
    await _save([..._running, until.toIso8601String()]);
  }

  /// Goes on as [next] once the time already paid is over.
  Future<void> switchTo(ProPlan next) async {
    final until = state?.until;
    if (until == null) return;
    await _save([..._running, until.toIso8601String(), next.name]);
  }

  /// Takes a [cancel] or [switchTo] back.
  Future<void> resume() async {
    if (state != null) await _save(_running);
  }

  /// Back to the free plan at once. Only test purchases can do this.
  Future<void> endNow() => _save(null);

  /// What is saved, with a switch that is due already made.
  List<String>? _current(DateTime today) {
    final saved = ref.read(sharedPreferencesProvider).getStringList(_key);
    return saved != null &&
            saved.length == 4 &&
            !today.isBefore(DateTime.parse(saved[2]))
        ? [saved[3], saved[2]]
        : saved;
  }

  /// The plan and its first day.
  List<String> get _running =>
      _current(ref.read(todayProvider))!.take(2).toList();

  Future<void> _save(List<String>? value) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await (value == null
        ? prefs.remove(_key)
        : prefs.setStringList(_key, value));
    ref.invalidateSelf();
  }
}

/// The first renewal after [today]. Counted from [start], so a plan bought on
/// the 31st renews on the last day of a short month and on the 31st again.
DateTime nextRenewal(ProPlan plan, DateTime start, DateTime today) {
  final step = plan == ProPlan.yearly ? 12 : 1;
  for (var months = step; ; months += step) {
    final lastDay = DateTime.utc(start.year, start.month + months + 1, 0);
    final day = start.day < lastDay.day
        ? DateTime.utc(start.year, start.month + months, start.day)
        : lastDay;
    if (day.isAfter(today)) return day;
  }
}
