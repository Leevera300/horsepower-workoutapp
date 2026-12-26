import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/domain/date_only.dart';
import 'package:uuid/uuid.dart';

typedef BodyWeight = ({DateTime date, double kg});

/// The weight known on [date]: the latest until then, or else the first one.
/// [weights] are oldest first.
double? weightOn(List<BodyWeight> weights, DateTime date) =>
    (weights.where((w) => !w.date.isAfter(date)).lastOrNull ??
            weights.firstOrNull)
        ?.kg;

/// Body weight by day. The profile always has the latest one.
class BodyWeightRepository {
  BodyWeightRepository(this._db);

  final AppDatabase _db;

  static const _day = DateOnlyConverter();

  /// Oldest first.
  Stream<List<BodyWeight>> watch() => _all.watch().map(_toModels);

  /// Oldest first.
  Future<List<BodyWeight>> load() async => _toModels(await _all.get());

  SimpleSelectStatement<$BodyWeightsTable, BodyWeightRow> get _all =>
      _db.select(_db.bodyWeights)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([(t) => OrderingTerm(expression: t.date)]);

  static List<BodyWeight> _toModels(List<BodyWeightRow> rows) => [
    for (final r in rows) (date: _day.fromJson(r.date), kg: r.weightKg),
  ];

  /// Replaces what [date] had.
  Future<void> save(DateTime date, double kg) => _db.transaction(() async {
    final now = DateTime.now().toUtc();
    await _db
        .into(_db.bodyWeights)
        .insert(
          BodyWeightsCompanion.insert(
            id: const Uuid().v4(),
            updatedAt: now,
            date: _day.toJson(date),
            weightKg: kg,
          ),
          onConflict: DoUpdate(
            (_) => BodyWeightsCompanion(
              updatedAt: Value(now),
              deletedAt: const Value(null),
              weightKg: Value(kg),
            ),
            target: [_db.bodyWeights.date],
          ),
        );
    await _updateProfile(now);
  });

  Future<void> delete(DateTime date) => _db.transaction(() async {
    final now = DateTime.now().toUtc();
    await (_db.update(
      _db.bodyWeights,
    )..where((t) => t.date.equals(_day.toJson(date)))).write(
      BodyWeightsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
    await _updateProfile(now);
  });

  Future<void> _updateProfile(DateTime now) async {
    final latest =
        await (_db.select(_db.bodyWeights)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.desc(t.date)])
              ..limit(1))
            .getSingleOrNull();
    if (latest == null) return;
    await (_db.update(_db.profiles)..where(
          (t) =>
              t.deletedAt.isNull() & t.weightKg.equals(latest.weightKg).not(),
        ))
        .write(
          ProfilesCompanion(
            weightKg: Value(latest.weightKg),
            updatedAt: Value(now),
          ),
        );
  }
}

final bodyWeightRepositoryProvider = Provider<BodyWeightRepository>(
  (ref) => BodyWeightRepository(ref.watch(databaseProvider)),
);

final bodyWeightsProvider = StreamProvider<List<BodyWeight>>(
  (ref) => ref.watch(bodyWeightRepositoryProvider).watch(),
);
