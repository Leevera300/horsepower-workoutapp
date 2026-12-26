import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:uuid/uuid.dart';

/// Medals for money, always ₩11 each; a bigger pack adds a bigger share of
/// free ones. Prices in won.
enum MedalPack {
  small(100, 10, 1100),
  medium(300, 45, 3300),
  large(500, 100, 5500),
  huge(1000, 300, 11000);

  MedalPack(this.medals, this.bonus, this.price);

  final int medals;

  /// Counts as free medals.
  final int bonus;
  final int price;
}

/// Test purchases for now: nothing is charged. Later (#36): the store confirms
/// the payment first, and entries marked `test` are removed.
class MedalStore {
  MedalStore(this._db, this._ledger, this._clock);

  final AppDatabase _db;
  final LedgerRepository _ledger;
  final DateTime Function() _clock;

  Future<void> buy(MedalPack pack) => _ledger.append([
    _entry(MedalReason.medalPurchase, pack.medals, {
      'pack': pack.name,
      'price': pack.price,
    }),
    _entry(MedalReason.medalPackBonus, pack.bonus, {'pack': pack.name}),
  ]);

  /// Deletes all user data but the bought medals still left.
  Future<void> resetData() => _db.transaction(() async {
    final paid = medalSplit(await _ledger.load()).paid;
    await _db.reset();
    if (paid > 0) {
      await _ledger.append([
        _entry(MedalReason.medalPurchase, paid, {'kept': true}),
      ]);
    }
  });

  MedalTransaction _entry(
    MedalReason reason,
    int amount,
    Map<String, Object?> params,
  ) => MedalTransaction(
    id: const Uuid().v4(),
    amount: amount,
    reason: reason,
    createdAt: _clock().toUtc(),
    params: {...params, 'test': true},
  );
}

final medalStoreProvider = Provider<MedalStore>(
  (ref) => MedalStore(
    ref.watch(databaseProvider),
    ref.watch(ledgerRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
