import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/exercise_progress.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/features/stats/progress_metric_format.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/data_gate.dart';
import 'package:horsepower/shared/exercise_name.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';

/// How one exercise develops, a point per workout.
class ExerciseProgressScreen extends ConsumerStatefulWidget {
  const ExerciseProgressScreen(this.id, {super.key});

  final String id;

  @override
  ConsumerState<ExerciseProgressScreen> createState() => _State();
}

class _State extends ConsumerState<ExerciseProgressScreen> {
  ProgressMetric? _metric;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final history = ref.watch(workoutsProvider).value ?? const [];
    final metrics = progressMetrics(history, widget.id);
    final metric = metrics.contains(_metric) ? _metric! : metrics.firstOrNull;
    final name = exerciseName(l, widget.id);
    return Scaffold(
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(l.exerciseProgressTitle(name)),
        ),
      ),
      body: DataGate(
        child: SafeArea(
          child: metric == null
              ? Center(
                  child: Text(
                    l.progressEmpty,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    12,
                    AppSpacing.sm,
                    12,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (metrics.length > 1) ...[
                        SegmentedTabs<ProgressMetric>(
                          options: [
                            for (final m in metrics) (m, metricName(l, m)),
                          ],
                          selected: metric,
                          onChanged: (m) => setState(() => _metric = m),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      ProgressPanel(
                        // A new metric starts at its latest point.
                        key: ValueKey(metric),
                        metric: metric,
                        points: exerciseProgress(history, widget.id, metric),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

/// The chart of one [metric], with the picked point below it.
class ProgressPanel extends StatefulWidget {
  const ProgressPanel({
    required this.metric,
    required this.points,
    this.footer,
    super.key,
  });

  final ProgressMetric metric;
  final List<ProgressPoint> points;

  /// Below the chart, for the picked point.
  final Widget Function(ProgressPoint picked)? footer;

  @override
  State<ProgressPanel> createState() => _ProgressPanelState();
}

class _ProgressPanelState extends State<ProgressPanel> {
  /// The tapped point; the latest until then.
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    String k(String s) => ko ? keepAll(s) : s;
    const muted = TextStyle(color: AppColors.textMuted);
    final metric = widget.metric;
    final body = metric == ProgressMetric.bodyWeight;
    final points = widget.points;
    final last = points.length - 1;
    final selected = math.min(_picked ?? last, last);
    final starred = points.any((p) => p.isBest);
    return PanelCard(
      icon: Icons.show_chart,
      title: metricName(l, metric),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatMetric(l, metric, points.last.value),
              key: const Key('progressLatest'),
              style: t.displaySmall?.copyWith(
                color: AppColors.text,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Text(
            k(
              last == 0
                  ? (body ? l.bodyWeightOnePoint : l.progressOnePoint)
                  : formatChange(
                      l,
                      metric,
                      points.first.value,
                      points.last.value,
                    ),
            ),
            key: const Key('progressChange'),
            style: t.bodyMedium?.copyWith(
              color: AppColors.medalGold,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _Chart(
            metric: metric,
            points: points,
            selected: selected,
            onSelected: (i) => setState(() => _picked = i),
          ),
          const SizedBox(height: AppSpacing.sm),
          _Detail(
            metric: metric,
            point: points[selected],
            isFirst: selected == 0,
            onPrevious: selected > 0
                ? () => setState(() => _picked = selected - 1)
                : null,
            onNext: selected < last
                ? () => setState(() => _picked = selected + 1)
                : null,
          ),
          if (last > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              k(body ? l.bodyWeightTapHint : l.progressTapHint),
              style: muted,
            ),
          ],
          if (starred) Text(k(l.progressBestStar), style: muted),
          ?widget.footer?.call(points[selected]),
        ],
      ),
    );
  }
}

/// The selected workout, with buttons to its neighbours: points can be close
/// together, and a chart says nothing to a screen reader.
class _Detail extends StatelessWidget {
  const _Detail({
    required this.metric,
    required this.point,
    required this.isFirst,
    required this.onPrevious,
    required this.onNext,
  });

  final ProgressMetric metric;
  final ProgressPoint point;
  final bool isFirst;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final value = formatMetric(l, metric, point.value);
    final body = metric == ProgressMetric.bodyWeight;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.panelRaised,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        children: [
          IconButton(
            key: const Key('progressPrevious'),
            tooltip: body ? l.bodyWeightPrevious : l.progressPrevious,
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  children: [
                    Text(
                      formatDate(context, point.date),
                      style: t.bodySmall?.copyWith(color: AppColors.textMuted),
                    ),
                    Text(
                      point.reps == null ? value : '$value × ${point.reps}',
                      key: const Key('progressPicked'),
                      textAlign: TextAlign.center,
                      style: t.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (point.isBest)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.star,
                            size: 16,
                            color: AppColors.medalGold,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              l.progressNewBest,
                              style: const TextStyle(
                                color: AppColors.medalGold,
                              ),
                            ),
                          ),
                        ],
                      )
                    else if (isFirst)
                      Text(
                        body ? l.bodyWeightFirst : l.progressFirst,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            key: const Key('progressNext'),
            tooltip: body ? l.bodyWeightNext : l.progressNext,
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

/// Past this many points only the stars and the selected point are drawn.
const _maxDots = 40;

class _Chart extends StatelessWidget {
  const _Chart({
    required this.metric,
    required this.points,
    required this.selected,
    required this.onSelected,
  });

  final ProgressMetric metric;
  final List<ProgressPoint> points;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scale = math.min(MediaQuery.textScalerOf(context).scale(1), 1.5);
    final muted = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: AppColors.textMuted);
    // Up is always better, so paces are drawn upside down.
    final sign = metric.lowerIsBetter ? -1 : 1;
    final ys = [for (final p in points) sign * toAxis(l, metric, p.value)];
    final (:low, :high, :step) = axisRange(ys, metric);
    final xs = _positions(points);
    final single = points.length == 1;
    String date(DateTime d) =>
        MaterialLocalizations.of(context).formatShortMonthDay(d);
    final years = {for (final p in points) p.date.year}.length > 1;
    String edge(DateTime d) =>
        years ? MaterialLocalizations.of(context).formatShortDate(d) : date(d);
    const none = AxisTitles();
    final axisWidth = 48 * scale;
    return Column(
      children: [
        ExcludeSemantics(
          child: SizedBox(
            height: 220,
            child: LineChart(
              key: const Key('exerciseChart'),
              LineChartData(
                minX: single ? -1 : xs.first,
                maxX: single ? 1 : xs.last,
                minY: low,
                maxY: high,
                lineTouchData: LineTouchData(
                  handleBuiltInTouches: false,
                  touchSpotThreshold: 32,
                  touchCallback: (event, response) {
                    final i = response?.lineBarSpots?.firstOrNull?.spotIndex;
                    if (i != null && event.isInterestedForInteractions) {
                      onSelected(i);
                    }
                  },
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
                  rightTitles: const AxisTitles(
                    // Room for half a star at the last point.
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 12,
                      getTitlesWidget: _nothing,
                    ),
                  ),
                  bottomTitles: none,
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: step,
                      reservedSize: axisWidth,
                      getTitlesWidget: (v, meta) => SideTitleWidget(
                        meta: meta,
                        child: SizedBox(
                          width: axisWidth - 10,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              formatAxis(l, metric, v.abs()),
                              style: muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: [for (final (i, y) in ys.indexed) FlSpot(xs[i], y)],
                    color: AppColors.primary,
                    barWidth: 3,
                    shadow: Shadow(
                      color: AppColors.primary.withValues(alpha: 0.6),
                      blurRadius: 8,
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.primary.withValues(alpha: 0.12),
                      // Without it the area reaches to zero.
                      cutOffY: low,
                      applyCutOffY: true,
                    ),
                    dotData: FlDotData(
                      checkToShowDot: (_, _) => true,
                      getDotPainter: (_, _, _, i) => _PointPainter(
                        star: points[i].isBest,
                        selected: i == selected,
                        dot: points.length <= _maxDots || i == selected,
                      ),
                    ),
                  ),
                ],
              ),
              duration: Duration.zero,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Padding(
          padding: EdgeInsets.only(left: axisWidth, right: 12),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: single
                  ? WrapAlignment.center
                  : WrapAlignment.spaceBetween,
              children: [
                Text(edge(points.first.date), style: muted),
                if (!single && points.first.date != points.last.date)
                  Text(edge(points.last.date), style: muted),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static Widget _nothing(double _, TitleMeta _) => const SizedBox();

  /// Days since the first workout; several on one day share it out.
  static List<double> _positions(List<ProgressPoint> points) {
    final perDay = <DateTime, int>{};
    for (final p in points) {
      perDay[p.date] = (perDay[p.date] ?? 0) + 1;
    }
    final seen = <DateTime, int>{};
    return [
      for (final p in points)
        p.date.difference(points.first.date).inDays +
            (seen[p.date] = (seen[p.date] ?? -1) + 1) / perDay[p.date]!,
    ];
  }
}

/// Round grid lines around [ys], with room above for a star.
({double low, double high, double step}) axisRange(
  List<double> ys,
  ProgressMetric metric,
) {
  final min = ys.reduce(math.min);
  final max = ys.reduce(math.max);
  final clock = metric == ProgressMetric.pace || metric == ProgressMetric.time;
  final reps =
      metric == ProgressMetric.mostReps || metric == ProgressMetric.totalReps;
  // A flat line still gets a scale that fits its size.
  final rough = math.max(max - min, max.abs() * 0.1) / 3;
  final double step;
  if (clock) {
    const nice = [5, 10, 15, 30, 60, 120, 300, 600, 900, 1800, 3600, 7200];
    step = nice.firstWhere((s) => s >= rough, orElse: () => 14400).toDouble();
  } else {
    final power = math.pow(10, (math.log(rough) / math.ln10).floor());
    final nice = [1, 2, 5, 10].firstWhere((n) => n * power >= rough) * power;
    step = reps ? math.max(1, nice).toDouble() : nice.toDouble();
  }
  var low = ((min - step * 0.3) / step).floor() * step;
  if (min >= 0) low = math.max(0, low);
  var high = ((max + step * 0.5) / step).ceil() * step;
  if (max <= 0) high = math.min(0, high);
  return (low: low, high: high, step: step);
}

/// A dot, larger when selected, with a star above a new best.
class _PointPainter extends FlDotPainter {
  const _PointPainter({
    required this.star,
    required this.selected,
    required this.dot,
  });

  final bool star;
  final bool selected;
  final bool dot;

  @override
  void draw(Canvas canvas, FlSpot spot, Offset at) {
    if (dot) {
      final r = selected ? 7.0 : 4.5;
      canvas
        ..drawCircle(at, r, Paint()..color = AppColors.primary)
        ..drawCircle(
          at,
          r - 2.5,
          Paint()..color = selected ? AppColors.text : AppColors.bg,
        );
    }
    if (!star) return;
    final c = at - const Offset(0, 17);
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = c + Offset(math.cos(a), math.sin(a)) * (i.isEven ? 7 : 3);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = AppColors.medalGold);
  }

  @override
  Size getSize(FlSpot spot) => const Size.square(14);

  @override
  Color get mainColor => AppColors.primary;

  @override
  FlDotPainter lerp(FlDotPainter a, FlDotPainter b, double t) => b;

  @override
  List<Object?> get props => [star, selected, dot];
}
