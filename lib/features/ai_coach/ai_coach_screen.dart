import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/coach_controller.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/features/ai_coach/coach_section.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/features/log/planned_workout.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/exercise_name.dart';
import 'package:horsepower/shared/focus_text.dart';
import 'package:horsepower/shared/muscle_name.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/status_chip.dart';
import 'package:material_ui/material_ui.dart';

class AiCoachScreen extends ConsumerWidget {
  const AiCoachScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    String k(String s) => ko ? keepAll(s) : s;
    final trained = ref.watch(trainedThisWeekProvider);
    final suggestion = ref.watch(suggestionProvider);
    final coached = ref.watch(coachProvider.select((s) => s.answers != null));
    final first = ref.watch(workoutsProvider).value?.isEmpty ?? true;
    const gap = SizedBox(height: AppSpacing.md);
    final muted = t.bodyMedium?.copyWith(color: AppColors.textMuted);
    return Scaffold(
      appBar: AppBar(
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.aiCoach)),
      ),
      body: SafeArea(
        // Not a lazy list: it would drop half-given answers on scrolling.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.outline),
                    color: AppColors.panel,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    child: Text(
                      k(l.coachTestBadge),
                      textAlign: TextAlign.center,
                      style: t.labelLarge?.copyWith(color: AppColors.textMuted),
                    ),
                  ),
                ),
              ),
              gap,
              const CoachSection(),
              gap,
              PanelCard(
                icon: Icons.track_changes,
                title: l.missedMuscles,
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (trained.isEmpty) ...[
                        Text(k(l.aiCoachNoWorkouts), style: muted),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (suggestion.missed.isEmpty)
                        Text(k(l.aiCoachNothingMissed), style: muted)
                      else
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            for (final m in suggestion.missed)
                              StatusChip(
                                label: muscleName(l, m),
                                status: first
                                    ? ChipStatus.neutral
                                    : ChipStatus.missed,
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              // The coach's plan, or its advice to see a doctor, comes first.
              if (!coached) ...[
                gap,
                PanelCard(
                  icon: Icons.auto_awesome,
                  title: l.suggestedFocus,
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          k(focusTitle(l, suggestion.focus)),
                          style: t.headlineSmall?.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          k(focusBody(l, suggestion, first: first)),
                          style: t.bodyMedium,
                        ),
                        for (final id in suggestion.exerciseIds)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.md),
                            child: Row(
                              children: [
                                const ExcludeSemantics(
                                  child: Icon(
                                    Icons.fitness_center,
                                    size: 18,
                                    color: AppColors.secondary,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Text(
                                    k(exerciseName(l, id)),
                                    style: t.labelLarge,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          k(l.ruleSuggestion),
                          style: t.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (suggestion.exerciseIds.isEmpty)
                  NeonButton(
                    icon: Icons.add,
                    label: l.logWorkout,
                    onPressed: () => context.go('/log'),
                  )
                else
                  NeonButton(
                    key: const Key('coachStart'),
                    icon: Icons.play_arrow,
                    label: l.startSuggested,
                    onPressed: () {
                      ref
                          .read(plannedWorkoutProvider.notifier)
                          .plan(suggestedWorkout(ref, l));
                      context.go('/log');
                    },
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
