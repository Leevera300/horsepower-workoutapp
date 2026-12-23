import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/data/workout_service.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/stats/formulas.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/log/planned_workout.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/exercise_name.dart';
import 'package:horsepower/shared/muscle_name.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/report_failure.dart';
import 'package:horsepower/shared/status_chip.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';

class WorkoutDetailScreen extends ConsumerStatefulWidget {
  const WorkoutDetailScreen(this.id, {super.key});

  final String id;

  @override
  ConsumerState<WorkoutDetailScreen> createState() => _DetailState();
}

class _DetailState extends ConsumerState<WorkoutDetailScreen> {
  /// While deleting, the workout stays on screen after the database drops it.
  bool _deleting = false;
  Workout? _shown;

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final service = ref.read(workoutServiceProvider);
    final lost = await service.medalsLostByDelete(widget.id);
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.panelRaised,
        title: Text(l.historyDeleteTitle),
        scrollable: true,
        content: Text(
          lost > 0
              ? '${l.historyDeleteBody}\n\n${l.historyDeleteMedals(lost)}'
              : l.historyDeleteBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.historyCancel),
          ),
          TextButton(
            key: const Key('confirmDelete'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              l.historyDelete,
              style: const TextStyle(color: AppColors.warning),
            ),
          ),
        ],
      ),
    );
    if (!(ok ?? false) || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _deleting = true);
    try {
      await service.delete(widget.id);
    } on Object catch (e, stack) {
      reportFailure(e, stack, messenger, l.actionFailed);
      if (mounted) setState(() => _deleting = false);
      return;
    }
    if (!mounted) return;
    // The user may have gone back, or elsewhere, in the meantime.
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) {
      setState(() => _deleting = false);
      return;
    }
    final router = GoRouter.of(context);
    router.canPop() ? router.pop() : router.go('/history');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final all = ref.watch(workoutsProvider).value;
    final found = all?.where((w) => w.id == widget.id).firstOrNull;
    final workout = found ?? (_deleting ? _shown : null);
    _shown = workout;
    return Scaffold(
      appBar: AppBar(title: Text(l.workoutLog)),
      body: workout == null
          ? all == null
                ? const SizedBox()
                : Center(child: Text(l.historyNotFound))
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  ..._sections(context, l, workout),
                  // A run alone has no sets to repeat.
                  if (workout.exercises.any((e) => e.exerciseId != 'running'))
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: NeonButton(
                        icon: Icons.replay,
                        label: l.historyRepeat,
                        onPressed: () {
                          ref
                              .read(plannedWorkoutProvider.notifier)
                              .plan(workout);
                          context.go('/log');
                        },
                      ),
                    ),
                  NeonOutlinedButton(
                    icon: Icons.edit_outlined,
                    label: l.historyEdit,
                    onPressed: () => context.push('/workout/${widget.id}/edit'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  NeonOutlinedButton(
                    icon: Icons.delete_outline,
                    label: l.historyDelete,
                    onPressed: _deleting ? null : _delete,
                  ),
                ],
              ),
            ),
    );
  }

  List<Widget> _sections(BuildContext context, AppLocalizations l, Workout w) {
    const gap = SizedBox(height: AppSpacing.md);
    const muted = TextStyle(color: AppColors.textMuted);
    final volume = calculateWorkoutVolume(w);
    final run = runTotals(w);
    return [
      Text(
        w.name,
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      Text(formatDate(context, w.date), style: muted),
      gap,
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final m in detectMuscles(w.exercises))
            StatusChip(label: muscleName(l, m), status: ChipStatus.trained),
        ],
      ),
      gap,
      if (volume > 0) _Fact(l.totalVolume, formatVolume(l, volume)),
      if (run.km > 0) _Fact(l.distance, formatKm(l, run.km, decimals: 2)),
      if (run.seconds > 0) _Fact(l.duration, formatDuration(run.seconds)),
      if (run.km > 0 && run.seconds > 0)
        _Fact(l.averagePace, formatPace(l, run.km, run.seconds)),
      gap,
      for (final e in w.exercises) ...[
        PanelCard(
          title: exerciseName(l, e.exerciseId),
          trailing: TextButton.icon(
            key: Key('exerciseProgress_${e.exerciseId}'),
            onPressed: () => context.push('/exercise/${e.exerciseId}'),
            icon: const Icon(Icons.show_chart, size: 18),
            label: Text(l.progress),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, s) in e.sets.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text('${i + 1}.  ${formatSet(l, e.exerciseId, s)}'),
                ),
            ],
          ),
        ),
        gap,
      ],
      if (w.notes.isNotEmpty) ...[
        Text(l.notes, style: muted),
        Text(w.notes),
        gap,
      ],
    ];
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: AppSpacing.md,
      children: [
        Text(label),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
