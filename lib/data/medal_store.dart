import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:uuid/uuid.dart';

/// Medals for money. Prices in won; Michael has not confirmed them yet.
enum MedalPack {
  small(100, 1100),
  medium(350, 3300),
  large(700, 5500),
  huge(1500, 11000);

  MedalPack(this.medals, this.price);

  final int medals;
  final int price;
}

/// Test purchases for now: nothing is charged. Later (#36): the store confirms
/// the payment first, and entries marked `test` are removed.
class MedalStore {
  MedalStore(this._db, this._ledger, this._clock);

  final AppDatabase _db;
  final LedgerRepository _ledger;
  final DateTime Function() _clock;

  Future<void> buy(MedalPack pack) =>
      _add(pack.medals, {'pack': pack.name, 'price': pack.price});

  /// Deletes all user data but the bought medals still left.
  Future<void> resetData() => _db.transaction(() async {
    final paid = medalSplit(await _ledger.load()).paid;
    await _db.reset();
    if (paid > 0) await _add(paid, {'kept': true});
  });

  Future<void> _add(int medals, Map<String, Object?> params) => _ledger.append([
    MedalTransaction(
      id: const Uuid().v4(),
      amount: medals,
      reason: MedalReason.medalPurchase,
      createdAt: _clock().toUtc(),
      params: {...params, 'test': true},
    ),
  ]);
}

final medalStoreProvider = Provider<MedalStore>(
  (ref) => MedalStore(
    ref.watch(databaseProvider),
    ref.watch(ledgerRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
