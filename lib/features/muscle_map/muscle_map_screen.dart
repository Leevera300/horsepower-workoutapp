import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/features/muscle_map/sample_muscle_map_data.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/asset_slot.dart';
import 'package:horsepower/shared/muscle_name.dart';
import 'package:horsepower/shared/neon_progress_bar.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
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
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Flexible(child: AssetSlot(AssetSlotName.muscleFront)),
                  Flexible(child: AssetSlot(AssetSlotName.muscleBack)),
                ],
              ),
              gap,
              const _Legend(),
              gap,
              _Coverage(
                counts: _period == MusclePeriod.week ? data.week : data.month,
              ),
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
                        Text(k(name), style: t.labelMedium),
                        Text(
                          k(note),
                          style: t.bodySmall?.copyWith(
                            color: AppColors.textMuted,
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

  final Map<MuscleGroup, int> counts;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    final trained = counts.values.where((n) => n > 0).length;
    final highest = counts.values.fold(0, math.max);
    final scale = l.muscleMapScale;
    return PanelCard(
      title: l.muscleMapCoverage,
      trailing: Text(
        '$trained / ${MuscleGroup.values.length}',
        style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NeonProgressBar(value: trained / MuscleGroup.values.length),
          const SizedBox(height: AppSpacing.sm),
          for (final m in MuscleGroup.values)
            _MuscleRow(
              muscle: m,
              count: counts[m] ?? 0,
              value: highest == 0 ? 0 : (counts[m] ?? 0) / highest,
            ),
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
    required this.value,
  });

  final MuscleGroup muscle;
  final int count;
  final double value;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cardio = muscle == MuscleGroup.cardio;
    Widget fit(String s, Alignment a) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: a,
      child: Text(s, maxLines: 1),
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
              color: AppColors.musclePrimary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 4,
              child: fit(muscleName(l, muscle), Alignment.centerLeft),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 4,
              child: NeonProgressBar(
                value: value,
                color: AppColors.musclePrimary,
              ),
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
