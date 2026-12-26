import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/snapshot_repository.dart';
import 'package:horsepower/domain/user_stats.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/features/stats/stat_keys.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';

/// The last snapshot of each local day, oldest day first. [snapshots] are
/// oldest first.
List<({DateTime day, UserStats stats})> dailySnapshots(
  List<UserStats> snapshots,
) {
  final byDay = <DateTime, UserStats>{};
  for (final s in snapshots) {
    final at = s.computedAt.toLocal();
    byDay[DateTime.utc(at.year, at.month, at.day)] = s;
  }
  return [
    for (final day in byDay.keys.toList()..sort())
      (day: day, stats: byDay[day]!),
  ];
}

/// One stat over time, from the saved snapshots.
class ProgressChart extends ConsumerWidget {
  const ProgressChart({required this.statKey, super.key});

  final String statKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    final muted = t.labelSmall?.copyWith(color: AppColors.textMuted);
    final days = dailySnapshots(ref.watch(snapshotsProvider).value ?? const []);
    final title = '${l.progress} · ${l.statTitle(statKey)}';
    if (days.isEmpty) {
      return PanelCard(
        icon: Icons.show_chart,
        title: title,
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Text(
              ko ? keepAll(l.statsChartEmpty) : l.statsChartEmpty,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ),
        ),
      );
    }
    final spots = [
      for (final d in days)
        FlSpot(
          d.day.difference(days.first.day).inDays.toDouble(),
          statScore(d.stats, statKey).toDouble(),
        ),
    ];
    final top = spots.fold<double>(0, (m, s) => math.max(m, s.y));
    final step = math.max(5, (top / 80).ceil() * 20).toDouble();
    final maxY = (top / step).floor() * step + step;
    // Both ends carry the year once they are in different ones.
    final sameYear = days.first.day.year == days.last.day.year;
    String date(DateTime d) =>
        formatShortDay(context, d, thisYear: sameYear ? d.year : 0);
    final single = spots.length == 1;
    const none = AxisTitles();
    return PanelCard(
      icon: Icons.show_chart,
      title: title,
      child: Semantics(
        label:
            '$title, ${date(days.first.day)} ${spots.first.y.round()}, '
            '${date(days.last.day)} ${spots.last.y.round()}',
        excludeSemantics: true,
        child: Column(
          children: [
            SizedBox(
              height: 180,
              child: LineChart(
                key: const Key('progressChart'),
                LineChartData(
                  minX: single ? -1 : 0,
                  maxX: single ? 1 : spots.last.x,
                  minY: 0,
                  maxY: maxY,
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipColor: (_) => AppColors.panelRaised,
                      getTooltipItems: (touched) => [
                        for (final s in touched)
                          LineTooltipItem(
                            '${date(days[s.spotIndex].day)}\n${s.y.round()}',
                            const TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: step,
                    getDrawingHorizontalLine: (_) =>
                        const FlLine(color: AppColors.outline, strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: none,
                    rightTitles: none,
                    bottomTitles: none,
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: step,
                        reservedSize: 36,
                        getTitlesWidget: (v, meta) => SideTitleWidget(
                          meta: meta,
                          child: Text('${v.round()}', style: muted),
                        ),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      color: AppColors.primary,
                      barWidth: 3,
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppColors.primary.withValues(alpha: 0.18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.only(left: 36),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: single
                      ? WrapAlignment.center
                      : WrapAlignment.spaceBetween,
                  children: [
                    Text(date(days.first.day), style: muted),
                    if (!single) Text(date(days.last.day), style: muted),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
