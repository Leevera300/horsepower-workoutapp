import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/muscle_sets.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/features/muscle_map/body_figure.dart';
import 'package:horsepower/features/muscle_map/muscle_map_data.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/muscle_name.dart';
import 'package:horsepower/shared/neon_progress_bar.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
import 'package:horsepower/shared/whole_words.dart';
import 'package:material_ui/material_ui.dart';

enum MusclePeriod { week, month }

class MuscleMapScreen extends ConsumerStatefulWidget {
  const MuscleMapScreen({super.key});

  @override
  ConsumerState<MuscleMapScreen> createState() => _MuscleMapScreenState();
}

class _MuscleMapScreenState extends ConsumerState<MuscleMapScreen> {
  MusclePeriod _period = MusclePeriod.week;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final data = ref.watch(muscleMapDataProvider);
    final counts = _period == MusclePeriod.week ? data.week : data.month;
    const gap = SizedBox(height: AppSpacing.md);
    return Scaffold(
      appBar: AppBar(title: Text(l.muscleMap)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            12,
            AppSpacing.sm,
            12,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedTabs<MusclePeriod>(
                options: [
                  (MusclePeriod.week, l.muscleMapThisWeek),
                  (MusclePeriod.month, l.muscleMapThisMonth),
                ],
                selected: _period,
                onChanged: (p) => setState(() => _period = p),
              ),
              gap,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final side in BodySide.values)
                    Flexible(
                      child: BodyFigure(side: side, counts: counts),
                    ),
                ],
              ),
              gap,
              const _Legend(),
              gap,
              _Coverage(counts: counts),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    String k(String s) => ko ? keepAll(s) : s;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (color, name, note) in [
          (AppColors.musclePrimary, l.muscleMapPrimary, l.muscleMapPrimaryNote),
          (
            AppColors.muscleSecondary,
            l.muscleMapSecondary,
            l.muscleMapSecondaryNote,
          ),
          (
            AppColors.muscleUntrained,
            l.muscleMapUntrained,
            l.muscleMapUntrainedNote,
          ),
        ])
          Expanded(
            child: MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.only(top: 2, right: 6),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WholeWords(Text(k(name), style: t.labelMedium)),
                        WholeWords(
                          Text(
                            k(note),
                            style: t.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Coverage extends StatelessWidget {
  const _Coverage({required this.counts});

  final Map<MuscleGroup, SetCount> counts;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    SetCount of(MuscleGroup m) => counts[m] ?? (primary: 0, assisted: 0);
    // All sets that worked the group: one more never lowers the count.
    int shown(MuscleGroup m) => of(m).primary + of(m).assisted;
    final trained = [
      for (final m in MuscleGroup.values)
        if (shown(m) > 0) m,
    ];
    final missed = [
      for (final m in MuscleGroup.values)
        if (shown(m) == 0) m,
    ];
    final highest = MuscleGroup.values.map(shown).fold(0, math.max);
    final scale = l.muscleMapScale;
    Widget heading(Key key, String text, Color color) => Padding(
      key: key,
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Text(text, style: t.labelLarge?.copyWith(color: color)),
    );
    Widget row(MuscleGroup m) => _MuscleRow(
      muscle: m,
      count: shown(m),
      assistedOnly: of(m).primary == 0 && of(m).assisted > 0,
      value: highest == 0 ? 0 : shown(m) / highest,
    );
    return PanelCard(
      title: l.muscleMapCoverage,
      trailing: Text(
        '${trained.length} / ${MuscleGroup.values.length}',
        style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NeonProgressBar(value: trained.length / MuscleGroup.values.length),
          if (trained.isNotEmpty) ...[
            heading(
              const Key('muscleMapTrained'),
              l.trainedCount(trained.length),
              AppColors.primary,
            ),
            for (final m in trained) row(m),
          ],
          if (missed.isNotEmpty) ...[
            heading(
              const Key('muscleMapMissed'),
              // Nothing is missed before anything is trained.
              trained.isEmpty ? l.notTrainedYet : l.missedCount(missed.length),
              trained.isEmpty ? AppColors.textMuted : AppColors.warning,
            ),
            for (final m in missed) row(m),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            ko ? keepAll(scale) : scale,
            style: t.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _MuscleRow extends StatelessWidget {
  const _MuscleRow({
    required this.muscle,
    required this.count,
    required this.assistedOnly,
    required this.value,
  });

  final MuscleGroup muscle;
  final int count;
  final bool assistedOnly;
  final double value;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cardio = muscle == MuscleGroup.cardio;
    final color = muscleColor((
      primary: assistedOnly ? 0 : count,
      assisted: assistedOnly ? count : 0,
    ));
    Widget fit(String s, Alignment a, [TextStyle? style]) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: a,
      child: Text(s, maxLines: 1, style: style),
    );
    return MergeSemantics(
      key: ValueKey(muscle),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Icon(
              cardio ? Icons.directions_run : Icons.accessibility_new,
              size: 18,
              color: color,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  fit(muscleName(l, muscle), Alignment.centerLeft),
                  if (assistedOnly)
                    fit(
                      l.muscleMapSecondary,
                      Alignment.centerLeft,
                      t.labelSmall?.copyWith(color: color),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 4,
              child: NeonProgressBar(value: value, color: color),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 3,
              child: fit(
                cardio ? l.muscleMapSessions(count) : l.muscleMapSets(count),
                Alignment.centerRight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
