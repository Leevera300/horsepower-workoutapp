import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/data/coach_controller.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/calendar.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/coach.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:horsepower/domain/personal_record.dart';
import 'package:horsepower/domain/records.dart';
import 'package:horsepower/domain/stats/recalculate.dart';
import 'package:horsepower/domain/suggestion.dart';
import 'package:horsepower/domain/user_stats.dart';

// What the screens show, computed from the workouts, which are the only truth.

/// The device's calendar date. See [refreshToday].
final todayProvider = Provider<DateTime>(
  (ref) => todayOf(ref.watch(clockProvider)),
);

/// Moves [todayProvider] on if the calendar date changed, and returns it.
DateTime refreshToday(WidgetRef ref) {
  if (todayOf(ref.read(clockProvider)) != ref.read(todayProvider)) {
    ref.invalidate(todayProvider);
  }
  return ref.read(todayProvider);
}

/// The day the stats count from; see [trainingDay].
final trainingDayProvider = Provider<DateTime>(
  (ref) => trainingDay(
    ref.watch(workoutsProvider).value ?? const [],
    ref.watch(todayProvider),
  ),
);

/// Every record improvement in the history, oldest first.
final recordEventsProvider = Provider<List<PersonalRecord>>((ref) {
  final profile = ref.watch(profileProvider).value;
  return replayRecords(
    ref.watch(workoutsProvider).value ?? const [],
    fallbackBodyweightKg: profile?.weightKg ?? 0,
    fallbackAge: profile?.age ?? 0,
  );
});

final standingRecordsProvider = Provider<Map<RecordType, PersonalRecord>>(
  (ref) => currentRecords(ref.watch(recordEventsProvider)),
);

/// Scores as of today; all zero without workouts.
final statsProvider = Provider<UserStats>(
  (ref) => recalculateStats(
    ref.watch(workoutsProvider).value ?? const [],
    ref.watch(recordEventsProvider),
    ref.watch(trainingDayProvider),
    'live',
    ref.watch(clockProvider)(),
  ),
);

/// What the ledger adds up to; see [medalBalance] for when it is negative.
final ledgerSumProvider = Provider<int>(
  (ref) => medalBalance(ref.watch(ledgerProvider).value ?? const []),
);

/// The medals there are to spend, never below zero.
final medalBalanceProvider = Provider<int>(
  (ref) => math.max(0, ref.watch(ledgerSumProvider)),
);

/// What to train next, fitted to the profile.
final suggestionProvider = Provider<Suggestion>((ref) {
  final profile = ref.watch(profileProvider).value;
  return suggestFocus(
    ref.watch(trainedThisWeekProvider),
    equipment: profile?.equipment ?? const [],
    experience: profile?.trainingExperience ?? TrainingExperience.intermediate,
    goal: profile?.goal ?? TrainingGoal.health,
    // What hurts, as told to the coach, counts for every suggestion.
    ruledOut: ref.watch(
      coachProvider.select((s) => ruledOutExercises(s.answers?.injuries ?? {})),
    ),
  );
});

/// Muscle groups trained in this calendar week.
final trainedThisWeekProvider = Provider<Set<MuscleGroup>>(
  (ref) => detectMuscles(
    trainedInWeek(
      ref.watch(workoutsProvider).value ?? const [],
      ref.watch(todayProvider),
    ).expand((w) => w.exercises),
  ),
);
