import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/calendar.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/stats/formulas.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/muscle_name.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';

/// Saved workouts by week, newest first.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final workouts = ref.watch(workoutsProvider).value;
    final rows = <Widget>[];
    DateTime? week;
    for (final w in workouts ?? const <Workout>[]) {
      if (weekStart(w.date) != week) {
        week = weekStart(w.date);
        rows.add(
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.sm,
              bottom: AppSpacing.sm,
            ),
            child: Semantics(
              header: true,
              child: Text(
                l.historyWeekOf(formatDate(context, week)),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
      }
      rows.add(_WorkoutCard(w));
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.historyTitle)),
      body: workouts == null
          ? const SizedBox()
          : workouts.isEmpty
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  children: [
                    const Icon(
                      Icons.fitness_center,
                      size: 48,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(l.noWorkoutsYet, textAlign: TextAlign.center),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l.historyEmpty,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    NeonButton(
                      label: l.logWorkout,
                      onPressed: () => context.go('/log'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: rows,
            ),
    );
  }
}

class _WorkoutCard extends StatelessWidget {
  const _WorkoutCard(this.workout);

  final Workout workout;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final muscles = detectMuscles(workout.exercises);
    final volume = calculateWorkoutVolume(workout);
    final run = runTotals(workout);
    const muted = TextStyle(color: AppColors.textMuted);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: NeonFrame(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.panel),
            onTap: () => context.push('/workout/${workout.id}'),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    workout.name,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(formatDate(context, workout.date), style: muted),
                  if (muscles.isNotEmpty)
                    Text(
                      muscles.map((m) => muscleName(l, m)).join(' · '),
                      style: muted,
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.lg,
                    children: [
                      for (final value in [
                        if (volume > 0) formatVolume(l, volume),
                        if (run.km > 0) formatKm(l, run.km),
                      ])
                        Text(
                          value,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
