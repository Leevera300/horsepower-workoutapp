import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/data/workout_service.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/stats/formulas.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/exercise_name.dart';
import 'package:horsepower/shared/muscle_name.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/status_chip.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';

class WorkoutDetailScreen extends ConsumerWidget {
  const WorkoutDetailScreen(this.id, {super.key});

  final String id;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.panelRaised,
        title: Text(l.historyDeleteTitle),
        content: Text(l.historyDeleteBody),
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
    if (!(ok ?? false) || !context.mounted) return;
    final router = GoRouter.of(context);
    await ref.read(workoutServiceProvider).delete(id);
    router.canPop() ? router.pop() : router.go('/history');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final all = ref.watch(workoutsProvider).value;
    final workout = all?.where((w) => w.id == id).firstOrNull;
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
                  NeonButton(
                    icon: Icons.edit_outlined,
                    label: l.historyEdit,
                    onPressed: () => context.push('/workout/$id/edit'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  NeonOutlinedButton(
                    icon: Icons.delete_outline,
                    label: l.historyDelete,
                    onPressed: () => _delete(context, ref),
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
    String line(WorkoutSet s) => [
      if (s.weightKg != null) l.kgValue(s.weightKg!),
      if (s.reps != null) '× ${s.reps}',
      if (s.distanceKm != null) l.kmValue(s.distanceKm!),
      if (s.durationSeconds != null) formatDuration(s.durationSeconds!),
    ].join('  ');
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
      if (volume > 0) _Fact(l.totalVolume, l.kgValue(volume)),
      if (run.km > 0) _Fact(l.distance, l.kmValue(run.km)),
      if (run.seconds > 0) _Fact(l.duration, formatDuration(run.seconds)),
      if (run.km > 0 && run.seconds > 0)
        _Fact(l.averagePace, formatPace(l, run.km, run.seconds)),
      gap,
      for (final e in w.exercises) ...[
        PanelCard(
          title: exerciseName(l, e.exerciseId),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, s) in e.sets.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text('${i + 1}.  ${line(s)}'),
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
