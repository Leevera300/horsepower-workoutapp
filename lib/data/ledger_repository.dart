import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/domain/medal_transaction.dart';

/// Append-only medal history.
class LedgerRepository {
  LedgerRepository(this._db);

  final AppDatabase _db;

  SimpleSelectStatement<$MedalLedgerTable, LedgerRow> get _entries =>
      _db.select(_db.medalLedger)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([
          (t) => OrderingTerm.asc(t.createdAt),
          (t) => OrderingTerm.asc(t.rowId),
        ]);

  /// Oldest first.
  Stream<List<MedalTransaction>> watch() =>
      _entries.watch().map((rows) => rows.map(_toModel).toList());

  /// Oldest first.
  Future<List<MedalTransaction>> load() async =>
      (await _entries.get()).map(_toModel).toList();

  /// All or nothing. Throws if an entry repeats a (reason, periodKey).
  Future<void> append(Iterable<MedalTransaction> entries) =>
      _db.transaction(() async {
        final now = DateTime.now().toUtc();
        for (final t in entries) {
          await _db
              .into(_db.medalLedger)
              .insert(
                MedalLedgerCompanion.insert(
                  id: t.id,
                  amount: t.amount,
                  reason: t.reason,
                  createdAt: t.createdAt.toUtc(),
                  params: jsonEncode(t.params),
                  periodKey: Value(t.periodKey),
                  workoutId: Value(t.workoutId),
                  updatedAt: now,
                ),
              );
        }
      });

  static MedalTransaction _toModel(LedgerRow r) => MedalTransaction(
    id: r.id,
    amount: r.amount,
    reason: r.reason,
    createdAt: r.createdAt,
    params: jsonDecode(r.params) as Map<String, Object?>,
    periodKey: r.periodKey,
    workoutId: r.workoutId,
  );
}

final ledgerRepositoryProvider = Provider<LedgerRepository>(
  (ref) => LedgerRepository(ref.watch(databaseProvider)),
);

final ledgerProvider = StreamProvider<List<MedalTransaction>>(
  (ref) => ref.watch(ledgerRepositoryProvider).watch(),
);
