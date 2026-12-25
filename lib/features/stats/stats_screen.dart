import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/home/home_data.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/features/records/records_list.dart';
import 'package:horsepower/features/stats/body_weight_panel.dart';
import 'package:horsepower/features/stats/exercise_progress_list.dart';
import 'package:horsepower/features/stats/progress_chart.dart';
import 'package:horsepower/features/stats/radar_chart.dart';
import 'package:horsepower/features/stats/stat_keys.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/data_gate.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:horsepower/shared/neon_chip.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:horsepower/shared/neon_progress_bar.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/record_format.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
import 'package:material_ui/material_ui.dart';

enum StatsTab { overview, progress, prs }

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  StatsTab _tab = StatsTab.overview;
  String _stat = statKeys.first;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final data = ref.watch(homeDataProvider);
    const gap = SizedBox(height: AppSpacing.md);
    return ColoredBox(
      key: const Key('stats'),
      color: AppColors.bg,
      child: DataGate(
        child: SafeArea(
          bottom: false,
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
                Text(
                  l.stats,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                gap,
                SegmentedTabs<StatsTab>(
                  options: [
                    (StatsTab.overview, l.overview),
                    (StatsTab.progress, l.progress),
                    (StatsTab.prs, l.prs),
                  ],
                  selected: _tab,
                  onChanged: (t) => setState(() => _tab = t),
                ),
                gap,
                ...switch (_tab) {
                  StatsTab.overview => [
                    _RadarPanel(data: data),
                    gap,
                    const _DivisionTable(),
                    gap,
                    _OverallPanel(data: data),
                    gap,
                    const _PrSection(),
                  ],
                  StatsTab.progress => [
                    Wrap(
                      spacing: 6,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final key in statKeys)
                          NeonChip(
                            key: Key('progressChip_$key'),
                            label: l.statTitle(key),
                            selected: key == _stat,
                            onTap: () => setState(() => _stat = key),
                          ),
                      ],
                    ),
                    gap,
                    ProgressChart(statKey: _stat),
                    gap,
                    const BodyWeightPanel(),
                    gap,
                    const ExerciseProgressList(),
                  ],
                  StatsTab.prs => [const RecordsList()],
                },
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps Korean words whole when a label wraps.
String _words(BuildContext context, String s) =>
    Localizations.localeOf(context).languageCode == 'ko' ? keepAll(s) : s;

/// Coloured "(P)" after a score.
TextSpan _letterSpan(Division d) => TextSpan(
  text: ' (${divisionLetter(d)})',
  style: TextStyle(color: AppColors.division(d), fontWeight: FontWeight.w800),
);

class _RadarPanel extends StatelessWidget {
  const _RadarPanel({required this.data});

  final HomeData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = data.stats;
    // Clockwise from the top.
    final stats = [
      (
        'strength',
        l.strength,
        s.strength,
        Icons.fitness_center,
        AppColors.text,
      ),
      ('cardio', l.cardio, s.cardio, Icons.favorite_border, AppColors.warning),
      (
        'endurance',
        l.endurance,
        s.endurance,
        Icons.directions_run,
        AppColors.text,
      ),
      (
        'consistency',
        l.consistency,
        s.consistency,
        Icons.calendar_month,
        AppColors.medalGold,
      ),
      ('volume', l.volume, s.volume, Icons.bar_chart, AppColors.textMuted),
      (
        'muscleBalance',
        l.muscleBalance,
        s.muscleBalance,
        Icons.balance,
        AppColors.text,
      ),
    ];
    Widget label(int i) {
      final (key, name, score, icon, color) = stats[i];
      return _StatLabel(
        statKey: key,
        name: name,
        score: score,
        icon: icon,
        color: color,
      );
    }

    return PanelCard(
      title: l.yourStats,
      child: LayoutBuilder(
        builder: (context, box) {
          final double chartW = math.min(box.maxWidth * 0.48, 220);
          final chartH = chartW * 2 / math.sqrt(3);
          Widget side(int top, int bottom) => Expanded(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: chartH),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [label(top), label(bottom)],
              ),
            ),
          );
          return Column(
            children: [
              label(0),
              Row(
                children: [
                  side(5, 4),
                  CustomPaint(
                    key: const Key('statsRadar'),
                    size: Size(chartW, chartH),
                    painter: RadarPainter([for (final e in stats) e.$3]),
                  ),
                  side(1, 2),
                ],
              ),
              label(3),
            ],
          );
        },
      ),
    );
  }
}

class _StatLabel extends StatelessWidget {
  const _StatLabel({
    required this.statKey,
    required this.name,
    required this.score,
    required this.icon,
    required this.color,
  });

  final String statKey;
  final String name;
  final int score;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final division = Division.fromScore(score);
    void open() => context.push('/stat/$statKey');
    return Semantics(
      button: true,
      label: '$name, $score, ${divisionName(l, division)}',
      excludeSemantics: true,
      onTap: open,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('statsStat_$statKey'),
          borderRadius: BorderRadius.circular(AppRadius.control),
          onTap: open,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(width: 6),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // One word per line, shrunk rather than broken.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          name.replaceAll(' ', '\n'),
                          style: t.labelMedium?.copyWith(height: 1.2),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(
                          TextSpan(
                            text: '$score',
                            children: [_letterSpan(division)],
                          ),
                          maxLines: 1,
                          style: t.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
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
      ),
    );
  }
}

class _DivisionTable extends StatelessWidget {
  const _DivisionTable();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const style = TextStyle(fontWeight: FontWeight.w700);
    return PanelCard(
      title: l.statsDivisions,
      titleSuffix: l.statsUncapped,
      child: Column(
        children: [
          for (final d in Division.values.reversed)
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    // The row already reads the name.
                    ExcludeSemantics(child: DivisionBadge(d, dimension: 28)),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: Text(divisionName(l, d), style: style)),
                    Text(
                      d.maxScore == null
                          ? '${d.minScore}+'
                          : '${d.minScore} – ${d.maxScore}',
                      style: style,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OverallPanel extends StatelessWidget {
  const _OverallPanel({required this.data});

  final HomeData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final next = data.nextDivision;
    final big = MediaQuery.textScalerOf(context).scale(1) > 1.15;
    final score = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            text: '${l.overall}   ',
            children: [
              TextSpan(
                text: '${data.stats.overall}',
                style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
              _letterSpan(data.division),
            ],
          ),
          style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: AppSpacing.sm),
        NeonProgressBar(value: data.divisionProgress),
      ],
    );
    final goal = Column(
      crossAxisAlignment: big
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final s in [
          if (next == null)
            l.statsTopDivision
          else ...[
            l.nextDivisionLabel(divisionName(l, next), next.minScore),
            l.statsPointsTo(data.pointsLeft, divisionName(l, next)),
          ],
        ])
          Text(
            _words(context, s),
            textAlign: big ? TextAlign.start : TextAlign.end,
            style: t.labelMedium,
          ),
      ],
    );
    return NeonFrame(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: big
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  score,
                  const SizedBox(height: AppSpacing.sm),
                  goal,
                ],
              )
            : Row(
                children: [
                  Expanded(flex: 5, child: score),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(flex: 4, child: goal),
                ],
              ),
      ),
    );
  }
}

class _PrSection extends ConsumerWidget {
  const _PrSection();

  static const List<RecordType> _types = [
    RecordType.benchPress,
    RecordType.squat,
    RecordType.deadlift,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(standingRecordsProvider);
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    (IconData, String) look(RecordType type) => switch (type) {
      RecordType.benchPress => (Icons.fitness_center, l.benchPress),
      RecordType.squat => (Icons.emoji_events_outlined, l.squat),
      _ => (Icons.balance, l.deadlift),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.fitness_center,
              size: 20,
              color: AppColors.primary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: _words(context, l.statsPrsTitle),
                  children: [
                    TextSpan(
                      text: ' ${_words(context, l.statsPrsSuffix)}',
                      style: t.bodySmall?.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                ),
                style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.text,
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.only(left: AppSpacing.sm),
              ),
              onPressed: () => context.push('/records'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.statsViewAll),
                  const Icon(Icons.chevron_right, size: 20),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < _types.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: NeonFrame(
                  glowAlpha: 0.2,
                  radius: AppRadius.control,
                  child: MergeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.md,
                      ),
                      child: Column(
                        children: [
                          Icon(look(_types[i]).$1, size: 30),
                          const SizedBox(height: AppSpacing.xs),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              look(_types[i]).$2,
                              maxLines: 1,
                              style: t.bodySmall,
                            ),
                          ),
                          if (records[_types[i]] case final record?)
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                formatRecordValue(l, _types[i], record.value),
                                maxLines: 1,
                                style: t.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            )
                          else
                            Text(
                              _words(context, l.noRecordYet),
                              textAlign: TextAlign.center,
                              style: t.labelSmall?.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
