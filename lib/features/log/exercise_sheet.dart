import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/custom_exercise_repository.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/exercise.dart';
import 'package:horsepower/features/log/form_fields.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/exercise_name.dart';
import 'package:horsepower/shared/muscle_name.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/report_failure.dart';
import 'package:material_ui/material_ui.dart';

/// Returns the picked exercise id. Running has its own tab.
Future<String?> pickExercise(BuildContext context) =>
    showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColors.panel,
      builder: (_) => const _ExerciseSheet(),
    );

/// Common names that are not in the translated one.
const Map<String, String> _aliases = {
  'romanian_deadlift': 'rdl',
  'overhead_press': 'ohp military press 밀리터리 프레스',
  'push_up': 'press up pushups 팔굽혀펴기',
  'pull_up': '턱걸이',
  'chin_up': '턱걸이',
  'sit_up': 'situps abs 복근 싯업',
  'crunch': 'abs 복근',
  'leg_raise': 'abs 복근',
  'plank': 'abs 복근',
  'lateral_raise': 'side raise 사레레 측면',
  'db_bench_press': 'db',
  'db_row': 'db one arm',
  'incline_db_press': 'db incline bench',
  'cycling': 'bike spinning 자전거 사이클',
  'walking': 'treadmill 산책 트레드밀 런닝머신',
  'rowing_machine': 'erg',
  'barbell_row': 'bent over row',
  'lunge': 'split squat',
  'jump_rope': 'skipping',
};

/// Wider names for a muscle, in both languages.
String _bodyPart(MuscleGroup m) => switch (m) {
  MuscleGroup.quads ||
  MuscleGroup.hamstrings ||
  MuscleGroup.glutes ||
  MuscleGroup.calves => 'legs lowerbody 하체 다리',
  MuscleGroup.biceps || MuscleGroup.triceps => 'arms 팔',
  MuscleGroup.core => 'abs stomach 복근 배',
  _ => '',
};

class _ExerciseSheet extends ConsumerStatefulWidget {
  const _ExerciseSheet();

  @override
  ConsumerState<_ExerciseSheet> createState() => _ExerciseSheetState();
}

class _ExerciseSheetState extends ConsumerState<_ExerciseSheet> {
  String _query = '';

  static String _plain(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[\s\-]'), '')
      // Both spellings are common.
      .replaceAll('스쾃', '스쿼트');

  bool _matches(AppLocalizations l, Exercise e, String query) => [
    exerciseName(l, e.id),
    _aliases[e.id] ?? '',
    for (final m in e.muscles) ...[muscleName(l, m), _bodyPart(m)],
  ].any((s) => _plain(s).contains(query));

  Future<void> _create() async {
    final id = await showDialog<String>(
      context: context,
      builder: (_) => _NewExercise(_query.trim()),
    );
    if (id != null && mounted) Navigator.pop(context, id);
  }

  Future<void> _remove(Exercise e) async {
    final messenger = ScaffoldMessenger.of(context);
    final l = AppLocalizations.of(context);
    final failed = l.actionFailed;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.panelRaised,
        title: Text(exerciseName(l, e.id)),
        content: Text(l.logRemoveOwnBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            key: const Key('removeOwnConfirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.logRemoveOwnYes),
          ),
        ],
      ),
    );
    if (!(sure ?? false) || !mounted) return;
    try {
      await ref.read(customExerciseRepositoryProvider).remove(e.id);
    } on Object catch (e, stack) {
      reportFailure(e, stack, messenger, failed);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final query = _plain(_query);
    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
    Widget tile(Exercise e, {Widget? trailing}) => ListTile(
      key: Key('pick_${e.id}'),
      title: Text(exerciseName(l, e.id)),
      subtitle: Text(
        e.muscles.map((m) => muscleName(l, m)).join(' · '),
        style: const TextStyle(color: AppColors.textMuted),
      ),
      trailing: trailing,
      onTap: () => Navigator.pop(context, e.id),
    );

    final own = [
      for (final e in ownExercises)
        if (!e.hidden && _matches(l, e, query)) e,
    ];
    final rows = <Widget>[
      if (own.isNotEmpty) header(l.logMyExercises),
      for (final e in own)
        tile(
          e,
          trailing: IconButton(
            key: Key('removeOwn_${e.id}'),
            tooltip: l.logRemoveOwn,
            icon: const Icon(Icons.close, color: AppColors.textMuted),
            onPressed: () => _remove(e),
          ),
        ),
    ];
    for (final category in ExerciseCategory.values) {
      final matches = [
        for (final e in exerciseCatalog)
          if (e.category == category &&
              e.id != 'running' &&
              _matches(l, e, query))
            e,
      ];
      // Named like the search first, then those that work the muscle.
      final named = [
        for (final e in matches)
          if (_plain(exerciseName(l, e.id)).contains(query)) e,
      ];
      if (matches.isEmpty) continue;
      rows.addAll([
        header(switch (category) {
          ExerciseCategory.push => l.logCategoryPush,
          ExerciseCategory.pull => l.logCategoryPull,
          ExerciseCategory.legs => l.logCategoryLegs,
          ExerciseCategory.core => l.core,
          ExerciseCategory.cardio => l.muscleCardio,
        }),
        for (final e in {...named, ...matches}) tile(e),
      ]);
    }
    final typed = _query.trim();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.85,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: TextField(
                key: const Key('exerciseSearch'),
                onChanged: (v) => setState(() => _query = v),
                decoration: formDecoration(hint: l.logSearch),
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  if (rows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(l.logNoMatches, textAlign: TextAlign.center),
                    ),
                  ...rows,
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: NeonOutlinedButton(
                      key: const Key('createExercise'),
                      icon: Icons.add,
                      label: typed.isEmpty
                          ? l.logNewExercise
                          : l.logCreateExercise(typed),
                      onPressed: _create,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks what the user's own exercise is; pops with its id.
class _NewExercise extends ConsumerStatefulWidget {
  const _NewExercise(this.name);

  final String name;

  @override
  ConsumerState<_NewExercise> createState() => _NewExerciseState();
}

class _NewExerciseState extends ConsumerState<_NewExercise> {
  late final _name = TextEditingController(text: widget.name);
  MuscleGroup? _muscle;
  ExerciseTracking _tracking = ExerciseTracking.weightReps;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).actionFailed;
    try {
      navigator.pop(
        await ref
            .read(customExerciseRepositoryProvider)
            .add(
              name: _name.text.trim(),
              muscle: _muscle!,
              tracking: _tracking,
            ),
      );
    } on Object catch (e, stack) {
      reportFailure(e, stack, messenger, failed);
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ready = _name.text.trim().isNotEmpty && _muscle != null && !_saving;
    Widget chip(
      String key,
      String label,
      VoidCallback onTap, {
      required bool on,
    }) => ChoiceChip(
      key: Key(key),
      label: Text(label, style: const TextStyle(color: AppColors.text)),
      side: BorderSide(color: on ? AppColors.primary : AppColors.outline),
      backgroundColor: AppColors.bg,
      selectedColor: AppColors.primaryDim,
      checkmarkColor: AppColors.primary,
      selected: on,
      onSelected: (_) => setState(onTap),
    );
    return AlertDialog(
      backgroundColor: AppColors.panelRaised,
      scrollable: true,
      title: Text(l.logNewExercise),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('newExerciseName'),
            controller: _name,
            maxLength: 40,
            onChanged: (_) => setState(() {}),
            decoration: formDecoration(hint: l.logExerciseName),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(l.logMainMuscle),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final m in MuscleGroup.values)
                chip('newMuscle_${m.name}', muscleName(l, m), () {
                  _muscle = m;
                  // Cardio is mostly timed.
                  if (m == MuscleGroup.cardio) {
                    _tracking = ExerciseTracking.distanceTime;
                  }
                }, on: _muscle == m),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l.logTrackingTitle),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (t, label) in [
                (ExerciseTracking.weightReps, l.logTrackingWeight),
                (ExerciseTracking.bodyweight, l.logTrackingReps),
                (ExerciseTracking.distanceTime, l.logTrackingTime),
              ])
                chip(
                  'newTracking_${t.name}',
                  label,
                  () => _tracking = t,
                  on: _tracking == t,
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          key: const Key('newExerciseSave'),
          onPressed: ready ? _save : null,
          child: Text(l.logAddOwn),
        ),
      ],
    );
  }
}
