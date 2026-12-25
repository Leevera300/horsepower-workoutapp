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
import 'package:horsepower/domain/date_only.dart';
import 'package:horsepower/shared/units.dart';

part 'coach_controller.freezed.dart';
part 'coach_controller.g.dart';

/// What the coach keeps on this phone.
@freezed
abstract class CoachState with _$CoachState {
  const factory CoachState({
    CoachAnswers? answers,
    @Default(false) bool consent,
    CoachPlan? plan,

    /// The date and variant of the last new plan. Kept when the plan is
    /// deleted, or deleting would get around the wait.
    @DateOnlyConverter() DateTime? lastPlanOn,
    @Default(0) int lastVariant,
  }) = _CoachState;
  const CoachState._();

  factory CoachState.fromJson(Map<String, dynamic> json) =>
      _$CoachStateFromJson(json);

  /// Whether a free user still waits for a new plan. For Pro too, who may be
  /// free again before the wait is over.
  bool waits(DateTime today) =>
      lastPlanOn != null && today.isBefore(nextPlanOn(lastPlanOn!, pro: false));

  /// Whether [canMakePlan] allows a plan with these answers.
  bool canMake({
    required int? days,
    required Set<BodyPart>? injuries,
    required DateTime today,
    required bool pro,
  }) => canMakePlan(
    answers,
    days: days,
    injuries: injuries,
    today: today,
    last: lastPlanOn,
    pro: pro,
    failed: plan == null,
  );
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
      if (!known) {
        return CoachState(
          lastPlanOn: saved.lastPlanOn,
          lastVariant: saved.lastVariant,
        );
      }
      // Plans saved before the date was kept.
      return saved.copyWith(
        lastPlanOn: saved.lastPlanOn ?? saved.plan?.createdOn,
      );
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

  CoachPlan? _plan(CoachAnswers answers, int variant) {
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
      variant: variant,
    );
  }

  /// A new plan for [answers], which the user consented to. False when no safe
  /// plan can be built; an earlier plan goes then, since it was made for other
  /// answers. The caller checks [CoachState.canMake].
  ///
  /// A plan made early, for changed injuries, takes the place of the last one:
  /// the wait does not start again, and it brings no other exercises than the
  /// injuries ask for.
  Future<bool> make(CoachAnswers answers, {required bool pro}) async {
    final today = ref.read(todayProvider);
    final last = state.lastPlanOn;
    final early = last != null && today.isBefore(nextPlanOn(last, pro: pro));
    final variant = last == null || early
        ? state.lastVariant
        : state.lastVariant + 1;
    final plan = _plan(answers, variant);
    await _save(
      CoachState(
        answers: answers,
        consent: true,
        plan: plan,
        lastPlanOn: early || plan == null ? last : today,
        lastVariant: plan == null ? state.lastVariant : variant,
      ),
    );
    return plan != null;
  }

  /// The same plan date and answers with today's weights, so it does not count
  /// against the limit. False, keeping the plan, when none can be built.
  Future<bool> adjust() async {
    final old = state.plan!;
    final plan = _plan(old.answers, old.variant);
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

  /// Deletes the plan and answers. Only the date and number of the last plan
  /// stay.
  Future<void> delete() => _save(
    CoachState(lastPlanOn: state.lastPlanOn, lastVariant: state.lastVariant),
  );

  /// Deletes everything but the date of the last plan, and that too once the
  /// wait is over.
  Future<void> reset() async {
    if (state.waits(ref.read(todayProvider))) {
      await _save(CoachState(lastPlanOn: state.lastPlanOn));
      return;
    }
    state = const CoachState();
    await ref.read(sharedPreferencesProvider).remove(_key);
  }
}
