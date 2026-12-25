import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/domain/ad_rewards.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:uuid/uuid.dart';

/// Pays out the ad rewards within their daily limits.
class AdRewardService {
  AdRewardService(this._db, this._ledger, this._clock);

  final AppDatabase _db;
  final LedgerRepository _ledger;
  final DateTime Function() _clock;

  /// Both return the medals added, zero when the limit is reached.
  Future<int> claimBonus() => _claim(
    (ledger) =>
        adBonus(ledger, todayOf(_clock), const Uuid().v4, _clock().toUtc()),
  );

  Future<int> claimDouble(String workoutId) => _claim(
    (ledger) => workoutDouble(
      ledger,
      workoutId,
      todayOf(_clock),
      const Uuid().v4,
      _clock().toUtc(),
    ),
  );

  Future<int> _claim(
    MedalTransaction? Function(List<MedalTransaction> ledger) next,
  ) => _db.transaction(() async {
    final entry = next(await _ledger.load());
    if (entry == null) return 0;
    await _ledger.append([entry]);
    return entry.amount;
  });
}

final adRewardServiceProvider = Provider<AdRewardService>(
  (ref) => AdRewardService(
    ref.watch(databaseProvider),
    ref.watch(ledgerRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
