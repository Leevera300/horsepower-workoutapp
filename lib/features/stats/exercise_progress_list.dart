import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/exercise_progress.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/features/stats/progress_metric_format.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/exercise_name.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/target_muscles.dart';
import 'package:material_ui/material_ui.dart';

/// Every exercise the user has done, each opening its chart. Nothing before
/// the first workout.
class ExerciseProgressList extends ConsumerWidget {
  const ExerciseProgressList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final history = ref.watch(workoutsProvider).value ?? const <Workout>[];
    final ids = [
      for (final id in trainedExercises(history))
        if (progressMetrics(history, id).isNotEmpty) id,
    ];
    if (ids.isEmpty) return const SizedBox();
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    return PanelCard(
      icon: Icons.fitness_center,
      title: l.exerciseProgressList,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ko
                ? keepAll(l.exerciseProgressListHint)
                : l.exerciseProgressListHint,
            style: const TextStyle(color: AppColors.textMuted),
          ),
          for (final id in ids) _Row(id: id, history: history),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.id, required this.history});

  final String id;
  final List<Workout> history;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final metric = progressMetrics(history, id).first;
    final latest = exerciseProgress(history, id, metric).last;
    return MergeSemantics(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('exerciseRow_$id'),
          borderRadius: BorderRadius.circular(AppRadius.control),
          onTap: () => context.push('/exercise/$id'),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exerciseName(l, id),
                        style: t.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TargetMuscles(id),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  formatMetric(l, metric, latest.value),
                  style: t.bodyLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
