import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/preferences.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/coach.dart';
import 'package:horsepower/shared/units.dart';

part 'coach_controller.freezed.dart';
part 'coach_controller.g.dart';

/// The Pro membership replaces this.
final coachProProvider = Provider<bool>((ref) => false);

/// What the coach keeps on this phone.
@freezed
abstract class CoachState with _$CoachState {
  const factory CoachState({
    CoachAnswers? answers,
    @Default(false) bool consent,
    CoachPlan? plan,
  }) = _CoachState;

  factory CoachState.fromJson(Map<String, dynamic> json) =>
      _$CoachStateFromJson(json);
}

final coachProvider = NotifierProvider<CoachController, CoachState>(
  CoachController.new,
);

class CoachController extends Notifier<CoachState> {
  static const _key = 'coach';

  @override
  CoachState build() {
    final json = ref.read(sharedPreferencesProvider).getString(_key);
    if (json == null) return const CoachState();
    try {
      final saved = CoachState.fromJson(
        jsonDecode(json) as Map<String, dynamic>,
      );
      final known = (saved.plan?.days ?? const []).every(
        (d) => d.exercises.every((e) => exerciseById(e.exerciseId) != null),
      );
      return known ? saved : const CoachState();
    } on Object {
      return const CoachState();
    }
  }

  Future<void> _save(CoachState next) async {
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, jsonEncode(next.toJson()));
  }

  CoachPlan? _plan(CoachAnswers answers) {
    final profile =
        ref.read(profileProvider).value ?? ref.read(initialProfileProvider)!;
    return makePlan(
      profile: profile,
      answers: answers,
      level: currentLevel(profile, ref.read(standingRecordsProvider)),
      workouts: ref.read(workoutsProvider).value ?? const [],
      today: ref.read(todayProvider),
      now: ref.read(clockProvider)().toUtc(),
      pounds: ref.read(unitsProvider) == Units.imperial,
    );
  }

  /// A new plan for [answers], which the user consented to. False when no safe
  /// plan can be built; an earlier plan goes then, since it was made for other
  /// answers. The caller checks [canMakePlan].
  Future<bool> make(CoachAnswers answers) async {
    final plan = _plan(answers);
    await _save(CoachState(answers: answers, consent: true, plan: plan));
    return plan != null;
  }

  /// The same plan date and answers with today's weights, so it does not count
  /// against the limit. False, keeping the plan, when none can be built.
  Future<bool> adjust() async {
    final old = state.plan!;
    final plan = _plan(old.answers);
    if (plan == null) return false;
    await _save(
      state.copyWith(
        plan: plan.copyWith(
          createdAt: old.createdAt,
          createdOn: old.createdOn,
          adjusted: true,
        ),
      ),
    );
    return true;
  }

  Future<void> delete() async {
    state = const CoachState();
    await ref.read(sharedPreferencesProvider).remove(_key);
  }
}
