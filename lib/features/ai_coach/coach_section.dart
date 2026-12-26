import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/coach_controller.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/pro_membership.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/coach.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/profile.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/features/log/planned_workout.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/exercise_name.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/neon_chip.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/profile_labels.dart';
import 'package:horsepower/shared/status_chip.dart';
import 'package:horsepower/shared/target_muscles.dart';
import 'package:horsepower/shared/units.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';

const _gap = SizedBox(height: AppSpacing.md);
const _small = SizedBox(height: AppSpacing.sm);

String _areaName(AppLocalizations l, MajorArea a) => switch (a) {
  MajorArea.chest => l.chest,
  MajorArea.back => l.back,
  MajorArea.shoulders => l.shoulders,
  MajorArea.arms => l.coachAreaArms,
  MajorArea.legs => l.coachAreaLegs,
  MajorArea.core => l.core,
};

String _partName(AppLocalizations l, BodyPart p) => switch (p) {
  BodyPart.shoulder => l.coachBodyShoulder,
  BodyPart.elbowWrist => l.coachBodyElbowWrist,
  BodyPart.lowerBack => l.coachBodyLowerBack,
  BodyPart.hip => l.coachBodyHip,
  BodyPart.knee => l.coachBodyKnee,
  BodyPart.ankle => l.coachBodyAnkle,
};

String _kindName(AppLocalizations l, PlanDayKind k) => switch (k) {
  PlanDayKind.fullBody => l.coachKindFullBody,
  PlanDayKind.upper => l.coachKindUpper,
  PlanDayKind.lower => l.coachKindLower,
  PlanDayKind.push => l.coachKindPush,
  PlanDayKind.pull => l.coachKindPull,
};

/// The coach: locked, the questions, or the plan.
class CoachSection extends ConsumerStatefulWidget {
  const CoachSection({super.key});

  @override
  ConsumerState<CoachSection> createState() => _CoachSectionState();
}

class _CoachSectionState extends ConsumerState<CoachSection> {
  int? _days;

  /// Null until answered; empty means that nothing hurts.
  Set<BodyPart>? _injuries;
  var _consent = false;
  var _editing = false;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  void _prefill() {
    final saved = ref.read(coachProvider);
    _days = saved.answers?.days;
    _injuries = saved.answers?.injuries;
    _consent = saved.consent;
    _failed = false;
  }

  String _k(String s) =>
      Localizations.localeOf(context).languageCode == 'ko' ? keepAll(s) : s;

  @override
  Widget build(BuildContext context) {
    // Nothing until both are read, so that the lock does not flash.
    final profile = ref.watch(profileProvider).value;
    final workouts = ref.watch(workoutsProvider).value;
    if (profile == null || workouts == null) return const SizedBox.shrink();
    final state = ref.watch(coachProvider);
    final plan = state.plan;
    final best = bestCoverage(workouts);
    final locked = plan == null && best.length < areasToUnlock;
    final l = AppLocalizations.of(context);
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: AppColors.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (locked)
          ..._locked(l, best)
        else ...[
          if (plan != null && !_editing)
            ..._plan(l, plan, workouts)
          else
            ..._questions(l, profile, plan),
          _gap,
          Text(_k(l.coachDisclaimer), style: muted),
        ],
        if (state.answers != null)
          TextButton(
            key: const Key('coachDelete'),
            style: TextButton.styleFrom(foregroundColor: AppColors.warning),
            onPressed: _delete,
            child: Text(_k(l.coachDelete), textAlign: TextAlign.center),
          ),
      ],
    );
  }

  List<Widget> _locked(AppLocalizations l, Set<MajorArea> best) => [
    PanelCard(
      icon: Icons.lock_outline,
      title: l.coachUnlockTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_k(l.coachUnlockBody(areasToUnlock, MajorArea.values.length))),
          _gap,
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final a in MajorArea.values)
                StatusChip(
                  key: Key('coachArea-${a.name}'),
                  label: _areaName(l, a),
                  status: best.contains(a)
                      ? ChipStatus.trained
                      : ChipStatus.missed,
                ),
            ],
          ),
          _small,
          Text(_k(l.coachCovered(best.length, areasToUnlock))),
          Text(
            _k(
              l.coachMissing(
                [
                  for (final a in MajorArea.values)
                    if (!best.contains(a)) _areaName(l, a),
                ].join(', '),
              ),
            ),
          ),
        ],
      ),
    ),
    _gap,
    NeonButton(
      key: const Key('coachLog'),
      icon: Icons.add,
      label: l.logWorkout,
      onPressed: () => context.go('/log'),
    ),
  ];

  List<Widget> _questions(
    AppLocalizations l,
    Profile profile,
    CoachPlan? plan,
  ) {
    final t = Theme.of(context).textTheme;
    final today = ref.watch(todayProvider);
    final pro = ref.watch(isProProvider);
    final saved = ref.watch(coachProvider);
    final blocked = !saved.canMake(
      days: _days,
      injuries: _injuries,
      today: today,
      pro: pro,
    );
    final injuries = _injuries;
    void answer(VoidCallback change) => setState(() {
      change();
      _failed = false;
    });
    final equipment = profile.equipment.isEmpty
        ? l.coachAnyEquipment
        : profile.equipment.map((e) => equipmentName(l, e)).join(', ');
    return [
      PanelCard(
        icon: Icons.event_note,
        title: l.coachQuestionsTitle,
        // The ink of the chips and the checkbox goes on this.
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _k(
                  '${goalName(l, profile.goal)} · '
                  '${experienceName(l, profile.trainingExperience)} · '
                  '$equipment',
                ),
              ),
              TextButton(
                onPressed: () => context.push('/settings/profile'),
                child: Text(l.settingsEditProfile),
              ),
              _small,
              Text(_k(l.coachDaysLabel), style: t.labelLarge),
              _small,
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (var d = 2; d <= 5; d++)
                    NeonChip(
                      key: Key('coachDays$d'),
                      label: '$d',
                      selected: _days == d,
                      onTap: () => answer(() => _days = d),
                    ),
                ],
              ),
              _gap,
              Text(_k(l.coachInjuriesLabel), style: t.labelLarge),
              _small,
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  NeonChip(
                    key: const Key('coachNoInjury'),
                    label: l.coachNothingHurts,
                    selected: injuries != null && injuries.isEmpty,
                    onTap: () => answer(() => _injuries = {}),
                  ),
                  for (final p in BodyPart.values)
                    NeonChip(
                      key: Key('coachInjury-${p.name}'),
                      label: _partName(l, p),
                      selected: injuries?.contains(p) ?? false,
                      onTap: () => answer(() {
                        final next = {...?injuries};
                        if (!next.remove(p)) next.add(p);
                        // Taking the last one back is not "nothing hurts".
                        _injuries = next.isEmpty ? null : next;
                      }),
                    ),
                ],
              ),
              _small,
              CheckboxListTile(
                key: const Key('coachConsent'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _consent,
                onChanged: (v) => answer(() => _consent = v ?? false),
                title: Text(_k(l.coachConsent), style: t.bodyMedium),
              ),
            ],
          ),
        ),
      ),
      _gap,
      if (_failed) ...[
        Text(
          _k(l.coachCannotBuild),
          style: const TextStyle(color: AppColors.warning),
        ),
        _small,
      ],
      if (blocked) ...[
        Text(
          _k(
            (saved.answers == null
                ? l.coachNextPlanAfterDelete
                : l.coachNextPlanOn)(
              formatDate(context, nextPlanOn(saved.lastPlanOn!, pro: pro)),
            ),
          ),
        ),
        _small,
      ],
      NeonButton(
        key: const Key('coachMake'),
        icon: Icons.auto_awesome,
        label: l.coachMakePlan,
        onPressed: _days == null || injuries == null || !_consent || blocked
            ? null
            : () => _make(CoachAnswers(days: _days!, injuries: injuries)),
      ),
      if (plan != null)
        TextButton(
          onPressed: () => setState(() {
            _prefill();
            _editing = false;
          }),
          child: Text(l.coachBackToPlan),
        ),
    ];
  }

  Future<void> _make(CoachAnswers answers) async {
    final today = refreshToday(ref);
    final pro = ref.read(isProProvider);
    if (!ref
        .read(coachProvider)
        .canMake(
          days: answers.days,
          injuries: answers.injuries,
          today: today,
          pro: pro,
        )) {
      return;
    }
    final built = await ref
        .read(coachProvider.notifier)
        .make(answers, pro: pro);
    if (!mounted) return;
    setState(() {
      _failed = !built;
      _editing = false;
    });
  }

  List<Widget> _plan(
    AppLocalizations l,
    CoachPlan plan,
    List<Workout> workouts,
  ) {
    final t = Theme.of(context).textTheme;
    final noWeight = plan.days.any(
      (d) => d.exercises.any(
        (e) =>
            e.kg == null &&
            exerciseById(e.exerciseId)!.tracking == ExerciseTracking.weightReps,
      ),
    );
    final more = workoutsBeforeAdjusting - workoutsSince(plan, workouts);
    return [
      Text(
        _k(
          plan.adjusted
              ? l.coachAdjusted
              // Only a plan made from few workouts is a first guess.
              : workouts.length - workoutsSince(plan, workouts) <
                    workoutsBeforeAdjusting
              ? l.coachEstimate
              : l.coachQuestionsTitle,
        ),
        style: t.headlineSmall?.copyWith(color: AppColors.primary),
      ),
      Text(
        _k(
          '${goalName(l, plan.goal)} · '
          '${l.coachLevel(experienceName(l, plan.level))}',
        ),
      ),
      for (final (i, day) in plan.days.indexed) ...[
        _gap,
        PanelCard(
          key: Key('coachDay$i'),
          icon: Icons.fitness_center,
          title: l.coachDay(i + 1, _kindName(l, day.kind)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final e in day.exercises) ...[
                Text(_k(exerciseName(l, e.exerciseId)), style: t.labelLarge),
                TargetMuscles(e.exerciseId),
                Text(
                  _amount(l, e),
                  style: t.bodyMedium?.copyWith(color: AppColors.textMuted),
                ),
                _small,
              ],
              if (day.exercises.any((e) => e.exerciseId == 'running')) ...[
                Text(_k(l.coachRunHint), style: t.bodySmall),
                _small,
              ],
              NeonButton(
                key: Key('coachStartDay$i'),
                icon: Icons.play_arrow,
                label: l.coachStartDay,
                onPressed: () => _start(l, day),
              ),
            ],
          ),
        ),
      ],
      if (noWeight) ...[_gap, Text(_k(l.coachWeightHint))],
      _gap,
      if (_failed) ...[
        Text(
          _k(l.coachCannotBuild),
          style: const TextStyle(color: AppColors.warning),
        ),
        _small,
      ],
      if (canAdjust(plan, workouts))
        NeonButton(
          key: const Key('coachAdjust'),
          icon: Icons.tune,
          label: l.coachAdjust,
          onPressed: _adjust,
        )
      else if (!plan.adjusted)
        Text(_k(l.coachMoreWorkouts(more))),
      _small,
      NeonOutlinedButton(
        key: const Key('coachChange'),
        label: l.coachChange,
        onPressed: () => setState(() {
          _prefill();
          _editing = true;
        }),
      ),
    ];
  }

  /// The units may have changed since the plan was made.
  double? _kg(AppLocalizations l, PlannedExercise e) =>
      e.kg == null ? null : plateKg(e.kg!, pounds: l.units.pounds);

  /// "3 × 8 · 60 kg", "3 × 30 s" or "20 min".
  String _amount(AppLocalizations l, PlannedExercise e) {
    final seconds = e.seconds;
    if (seconds != null) {
      return exerciseById(e.exerciseId)!.tracking ==
              ExerciseTracking.distanceTime
          ? l.coachMinutes(seconds ~/ 60)
          : l.coachHold(e.sets, seconds);
    }
    return [
      '${e.sets} × ${e.reps}',
      if (_kg(l, e) case final kg?) formatKg(l, kg),
    ].join(' · ');
  }

  Future<void> _adjust() async {
    final built = await ref.read(coachProvider.notifier).adjust();
    if (mounted) setState(() => _failed = !built);
  }

  void _start(AppLocalizations l, PlanDay day) {
    final today = refreshToday(ref);
    ref
        .read(plannedWorkoutProvider.notifier)
        .plan(
          Workout(
            id: '',
            name: _kindName(l, day.kind),
            date: today,
            createdAt: today,
            exercises: [
              for (final e in day.exercises)
                WorkoutExercise(
                  id: '',
                  exerciseId: e.exerciseId,
                  sets: [
                    for (var i = 0; i < e.sets; i++)
                      WorkoutSet(
                        id: '',
                        weightKg: _kg(l, e),
                        reps: e.reps,
                        durationSeconds: e.seconds,
                      ),
                  ],
                ),
            ],
          ),
        );
    context.go('/log');
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final last = ref.read(coachProvider).lastPlanOn;
    final pro = ref.read(isProProvider);
    final wait = waitsForPlan(last, today: refreshToday(ref), pro: pro);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.panel,
        scrollable: true,
        title: Text(_k(l.coachDeleteTitle)),
        content: Text(
          _k(
            [
              l.coachDeleteBody,
              if (wait)
                l.coachDeleteWait(
                  formatDate(context, nextPlanOn(last!, pro: pro)),
                ),
            ].join(' '),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('coachDeleteConfirm'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.warning,
              foregroundColor: AppColors.bg,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.coachDeleteConfirm),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !mounted) return;
    await ref.read(coachProvider.notifier).delete();
    if (!mounted) return;
    setState(() {
      _prefill();
      _editing = false;
    });
  }
}
