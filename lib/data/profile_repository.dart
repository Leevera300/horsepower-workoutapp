import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/data/body_weight_repository.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/profile.dart';

/// The one local profile.
class ProfileRepository {
  ProfileRepository(this._db, [this._clock = DateTime.now]);

  final AppDatabase _db;
  final DateTime Function() _clock;

  SimpleSelectStatement<$ProfilesTable, ProfileRow> get _current =>
      _db.select(_db.profiles)
        ..where((t) => t.deletedAt.isNull())
        ..limit(1);

  Stream<Profile?> watch() => _current.watchSingleOrNull().map(_toModel);

  Future<Profile?> load() async => _toModel(await _current.getSingleOrNull());

  /// A profile with a new id replaces the old one. A changed weight is also
  /// today's entry in the body weight history.
  Future<void> save(Profile p) => _db.transaction(() async {
    final now = DateTime.now().toUtc();
    final old = await load();
    await (_db.update(_db.profiles)
          ..where((t) => t.id.equals(p.id).not() & t.deletedAt.isNull()))
        .write(ProfilesCompanion(deletedAt: Value(now), updatedAt: Value(now)));
    await _db
        .into(_db.profiles)
        .insertOnConflictUpdate(
          ProfilesCompanion.insert(
            id: p.id,
            name: p.name,
            gender: p.gender,
            age: p.age,
            heightCm: p.heightCm,
            weightKg: p.weightKg,
            goal: p.goal,
            trainingExperience: p.trainingExperience,
            equipment: jsonEncode([for (final e in p.equipment) e.name]),
            createdAt: p.createdAt.toUtc(),
            updatedAt: now,
            deletedAt: const Value(null),
          ),
        );
    if (old?.id != p.id || old?.weightKg != p.weightKg) {
      await BodyWeightRepository(_db).save(todayOf(_clock), p.weightKg);
    }
  });

  static Profile? _toModel(ProfileRow? r) => r == null
      ? null
      : Profile(
          id: r.id,
          name: r.name,
          gender: r.gender,
          age: r.age,
          heightCm: r.heightCm,
          weightKg: r.weightKg,
          goal: r.goal,
          trainingExperience: r.trainingExperience,
          equipment: [
            for (final name in jsonDecode(r.equipment) as List)
              Equipment.values.byName(name as String),
          ],
          createdAt: r.createdAt,
        );
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) =>
      ProfileRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

final profileProvider = StreamProvider<Profile?>(
  (ref) => ref.watch(profileRepositoryProvider).watch(),
);
