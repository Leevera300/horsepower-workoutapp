import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/data/body_weight_repository.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/record_repository.dart';
import 'package:horsepower/data/snapshot_repository.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/calendar.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:horsepower/domain/personal_record.dart';
import 'package:horsepower/domain/profile.dart';
import 'package:horsepower/domain/records.dart';
import 'package:horsepower/domain/stats/formulas.dart';
import 'package:horsepower/domain/stats/recalculate.dart';
import 'package:horsepower/domain/user_stats.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:uuid/uuid.dart';

/// What one save changed.
class WorkoutSummary {
  const WorkoutSummary({
    required this.workout,
    required this.medals,
    required this.records,
    required this.before,
    required this.after,
    this.edited = false,
  });

  final Workout workout;

  /// Ledger entries appended by this save; reversals can be negative.
  final List<MedalTransaction> medals;

  /// Records this save set or changed; `previousValue` is the old one. The
  /// weekly types and the streak are the standing records after the save.
  final List<PersonalRecord> records;
  final UserStats before;
  final UserStats after;

  /// True when the workout existed before.
  final bool edited;

  Set<MuscleGroup> get muscles => detectMuscles(workout.exercises);

  /// Weight times reps, in kg.
  double get volume => calculateWorkoutVolume(workout);

  Division get divisionBefore => Division.fromScore(before.overall);
  Division get divisionAfter => Division.fromScore(after.overall);
}

/// The only way screens change workouts: records, medals and stats follow in
/// the same transaction.
class WorkoutService {
  WorkoutService(this._db, this._clock)
    : _workouts = WorkoutRepository(_db),
      _profiles = ProfileRepository(_db),
      _bodyWeights = BodyWeightRepository(_db),
      _records = RecordRepository(_db),
      _ledger = LedgerRepository(_db),
      _snapshots = SnapshotRepository(_db);

  final AppDatabase _db;
  final DateTime Function() _clock;
  final WorkoutRepository _workouts;
  final ProfileRepository _profiles;
  final BodyWeightRepository _bodyWeights;
  final RecordRepository _records;
  final LedgerRepository _ledger;
  final SnapshotRepository _snapshots;

  /// A new or moved workout gets the bodyweight of its date. The age is the
  /// one at the first save.
  Future<WorkoutSummary> save(Workout workout) => _db.transaction(() async {
    final profile = await _profiles.load();
    final old = await _workouts.load();
    final existing = old.where((w) => w.id == workout.id).firstOrNull;
    final saved = workout.copyWith(
      createdAt: existing?.createdAt ?? workout.createdAt,
      bodyweightKg: existing != null && existing.date == workout.date
          ? existing.bodyweightKg
          : weightOn(await _bodyWeights.load(), workout.date) ??
                profile?.weightKg,
      age: existing != null ? existing.age : profile?.age,
    );
    final oldEvents = _replay(old, profile);
    final before = _stats(old, oldEvents);
    await _workouts.save(saved);
    final (events, medals, after) = await _recompute(profile, saved.id);
    return WorkoutSummary(
      workout: saved,
      medals: medals,
      records: _newRecords(oldEvents, events, saved.id),
      before: before,
      after: after,
      edited: existing != null,
    );
  });

  /// These are totals over several workouts, so the one that holds them need
  /// not be the one saved.
  static const Set<RecordType> _runningTotals = {
    RecordType.mostWeeklyDistance,
    RecordType.mostWeeklyVolume,
    RecordType.longestStreak,
  };

  List<PersonalRecord> _newRecords(
    List<PersonalRecord> before,
    List<PersonalRecord> after,
    String workoutId,
  ) {
    final standing = currentRecords(before);
    final now = currentRecords(after);
    return [
      for (final r in after)
        if (!_runningTotals.contains(r.type) &&
            r.workoutId == workoutId &&
            // Not when a later workout already did better.
            r.id == now[r.type]?.id &&
            // An edit can also lower what stood.
            (standing[r.type] == null ||
                beats(r.type, r.value, standing[r.type]!.value)))
          // Added to the past, it still replaces the record of a later date.
          if (standing[r.type] case final s? when s.workoutId != workoutId)
            r.copyWith(previousValue: s.value)
          else
            r,
      for (final r in now.values)
        if (_runningTotals.contains(r.type) &&
            // The first week has nothing to beat.
            (r.type == RecordType.longestStreak || r.previousValue != null) &&
            r.value > (standing[r.type]?.value ?? 0) + 1e-9)
          r,
    ];
  }

  /// How many medals [delete] would take back.
  Future<int> medalsLostByDelete(String id) async {
    final profile = await _profiles.load();
    final history = [
      for (final w in await _workouts.load())
        if (w.id != id) w,
    ];
    return -medalBalance(
      _missingMedals(history, profile, await _ledger.load()),
    );
  }

  List<MedalTransaction> _missingMedals(
    List<Workout> history,
    Profile? profile,
    List<MedalTransaction> ledger,
  ) => reconcileLedger(
    desiredAwards(history, _replay(history, profile, asLogged: true)),
    ledger,
    const Uuid().v4,
    _clock().toUtc(),
  );

  Future<void> delete(String id) => _db.transaction(() async {
    final profile = await _profiles.load();
    await _workouts.softDelete(id);
    await _recompute(profile, id);
  });

  Future<(List<PersonalRecord>, List<MedalTransaction>, UserStats)> _recompute(
    Profile? profile,
    String workoutId,
  ) async {
    final history = await _workouts.load();
    final events = _replay(history, profile);
    await _records.replaceAll(events);
    final medals = _missingMedals(history, profile, await _ledger.load());
    await _ledger.append(medals);
    final stats = _stats(history, events);
    await _snapshots.add(stats, workoutId: workoutId);
    return (events, medals, stats);
  }

  List<PersonalRecord> _replay(
    List<Workout> history,
    Profile? profile, {
    bool asLogged = false,
  }) => replayRecords(
    history,
    asLogged: asLogged,
    fallbackBodyweightKg: profile?.weightKg ?? 0,
    fallbackAge: profile?.age ?? 0,
  );

  UserStats _stats(List<Workout> history, List<PersonalRecord> events) =>
      recalculateStats(
        history,
        events,
        trainingDay(history, todayOf(_clock)),
        const Uuid().v4(),
        _clock(),
      );
}

final workoutServiceProvider = Provider<WorkoutService>(
  (ref) =>
      WorkoutService(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

/// The last save, for `/workout-summary`.
class LastSummary extends Notifier<WorkoutSummary?> {
  @override
  WorkoutSummary? build() => null;

  // A method, not a setter: it is called through `.notifier`.
  // ignore: use_setters_to_change_properties
  void show(WorkoutSummary summary) => state = summary;
}

final lastSummaryProvider = NotifierProvider<LastSummary, WorkoutSummary?>(
  LastSummary.new,
);
