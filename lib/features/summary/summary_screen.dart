import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/workout_service.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:horsepower/domain/personal_record.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:horsepower/shared/medal_reason.dart';
import 'package:horsepower/shared/muscle_name.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/status_chip.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';

String _recordName(AppLocalizations l, RecordType t) => switch (t) {
  RecordType.benchPress => l.benchPress,
  RecordType.squat => l.squat,
  RecordType.deadlift => l.deadlift,
  RecordType.powerliftingTotal => l.powerliftingTotal,
  RecordType.fastestMile => l.fastestMile,
  RecordType.fastest5k => l.fastest5k,
  RecordType.longestRun => l.longestRun,
  RecordType.mostWeeklyDistance => l.weeklyDistance,
  RecordType.longestStreak => l.workoutStreak,
  RecordType.mostWeeklyVolume => l.weeklyVolume,
};

String _recordValue(AppLocalizations l, RecordType t, double v) => switch (t) {
  RecordType.fastestMile || RecordType.fastest5k => formatDuration(v.round()),
  RecordType.longestRun ||
  RecordType.mostWeeklyDistance => l.kmValue((v * 100).round() / 100),
  RecordType.longestStreak => l.rankingsDays(v.round()),
  _ => l.kgValue(v),
};

/// What the last save changed.
class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final summary = ref.watch(lastSummaryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.workoutSummary)),
      body: SafeArea(
        child: ListView(
          key: const Key('summary'),
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            if (summary == null)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Text(l.summaryEmpty, textAlign: TextAlign.center),
              )
            else
              ..._sections(context, l, summary),
            NeonButton(
              icon: Icons.check,
              label: l.summaryDone,
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/dashboard'),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _sections(
    BuildContext context,
    AppLocalizations l,
    WorkoutSummary s,
  ) {
    const gap = SizedBox(height: AppSpacing.md);
    const muted = TextStyle(color: AppColors.textMuted);
    const strong = TextStyle(
      color: AppColors.primary,
      fontWeight: FontWeight.w800,
    );
    final run = runTotals(s.workout);
    Widget pair(String label, String value, {TextStyle style = strong}) => Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: AppSpacing.md,
      children: [
        Text(label),
        Text(value, style: style),
      ],
    );
    final stats = [
      (l.overall, s.before.overall, s.after.overall),
      (l.strength, s.before.strength, s.after.strength),
      (l.endurance, s.before.endurance, s.after.endurance),
      (l.cardio, s.before.cardio, s.after.cardio),
      (l.consistency, s.before.consistency, s.after.consistency),
      (l.volume, s.before.volume, s.after.volume),
      (l.muscleBalance, s.before.muscleBalance, s.after.muscleBalance),
    ];
    String record(PersonalRecord r) => [
      if (r.previousValue != null) _recordValue(l, r.type, r.previousValue!),
      if (r.previousValue == null) '—',
      '→',
      _recordValue(l, r.type, r.value),
      if (r.isEstimate) '(${l.summaryEstimate})',
    ].join(' ');
    return [
      Text(
        s.workout.name,
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      Text(formatDate(context, s.workout.date), style: muted),
      gap,
      PanelCard(
        icon: Icons.accessibility_new,
        title: l.musclesWorked,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final m in s.muscles)
                  StatusChip(
                    label: muscleName(l, m),
                    status: ChipStatus.trained,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            pair(l.totalVolume, l.kgValue(s.volume)),
            if (run.km > 0) pair(l.distance, l.kmValue(run.km)),
            if (run.km > 0 && run.seconds > 0)
              pair(l.averagePace, formatPace(l, run.km, run.seconds)),
          ],
        ),
      ),
      gap,
      PanelCard(
        icon: Icons.military_tech,
        title: l.medalsEarned,
        accent: AppColors.medalGold,
        trailing: Text(
          _signed(medalBalance(s.medals)),
          key: const Key('summaryMedalTotal'),
          style: const TextStyle(
            color: AppColors.medalGold,
            fontWeight: FontWeight.w800,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s.medals.isEmpty) Text(l.summaryNoMedals, style: muted),
            for (final m in s.medals)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(child: Text(medalReasonText(l, m))),
                    Text(
                      _signed(m.amount),
                      style: const TextStyle(color: AppColors.medalGold),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      gap,
      PanelCard(
        icon: Icons.emoji_events,
        title: l.personalRecords,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s.records.isEmpty) Text(l.summaryNoPrs, style: muted),
            for (final r in s.records)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: pair(_recordName(l, r.type), record(r)),
              ),
          ],
        ),
      ),
      gap,
      PanelCard(
        icon: Icons.bar_chart,
        title: l.updatedStats,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (name, before, after) in stats)
              _StatRow(name, before, after),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
    ];
  }
}

String _signed(int n) => n > 0 ? '+$n' : '$n';

class _StatRow extends StatelessWidget {
  const _StatRow(this.name, this.before, this.after);

  final String name;
  final int before;
  final int after;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final old = Division.fromScore(before);
    final now = Division.fromScore(after);
    final changed = old != now;
    final delta = after - before;
    final row = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.md,
          children: [
            Text(name),
            Text(
              '$before → $after${delta == 0 ? '' : ' (${_signed(delta)})'}',
              style: TextStyle(
                color: delta > 0
                    ? AppColors.success
                    : delta < 0
                    ? AppColors.warning
                    : AppColors.textMuted,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        if (changed)
          Row(
            children: [
              DivisionBadge(now, dimension: 24),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  after > before
                      ? l.summaryNewDivision(divisionName(l, now))
                      : l.summaryDivisionChange(divisionName(l, now)),
                  style: TextStyle(
                    color: AppColors.division(now),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: !changed
          ? row
          : DecoratedBox(
              key: const Key('divisionChange'),
              decoration: BoxDecoration(
                color: AppColors.division(now).withValues(alpha: 0.12),
                border: Border.all(color: AppColors.division(now)),
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: row,
              ),
            ),
    );
  }
}
