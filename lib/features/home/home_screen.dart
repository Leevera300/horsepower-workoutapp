import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/home/sample_home_data.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/asset_slot.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:horsepower/shared/medal_balance_pill.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:horsepower/shared/neon_progress_bar.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/stat_card.dart';
import 'package:horsepower/shared/status_chip.dart';
import 'package:material_ui/material_ui.dart';

String _muscle(AppLocalizations l, MuscleGroup m) => switch (m) {
  MuscleGroup.chest => l.chest,
  MuscleGroup.back => l.back,
  MuscleGroup.shoulders => l.shoulders,
  MuscleGroup.biceps => l.biceps,
  MuscleGroup.triceps => l.triceps,
  MuscleGroup.quads => l.quads,
  MuscleGroup.hamstrings => l.hamstrings,
  MuscleGroup.glutes => l.glutes,
  MuscleGroup.calves => l.calves,
  MuscleGroup.core => l.core,
  MuscleGroup.cardio => l.muscleCardio,
};

/// Large text or narrow screens rearrange the denser sections.
bool _bigText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > 1.15;

const _hPad = 12.0;
const _gap = 10.0;

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final GlobalKey _divisionKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(homeDataProvider);
    final stack = _bigText(context);
    return ColoredBox(
      key: const Key('home'),
      color: AppColors.bg,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(_hPad, AppSpacing.sm, _hPad, _gap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(medals: data.medals),
              const SizedBox(height: _gap),
              _Hero(
                data: data,
                onInfo: () => Scrollable.ensureVisible(
                  _divisionKey.currentContext!,
                  duration: const Duration(milliseconds: 300),
                ),
              ),
              const SizedBox(height: _gap),
              _WeekRow(done: data.daysDone),
              const SizedBox(height: _gap),
              _StatsPanel(data: data),
              const SizedBox(height: _gap),
              if (stack) ...[
                _RecentPanel(data: data),
                const SizedBox(height: _gap),
                _MusclePanel(data: data),
              ] else
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _RecentPanel(data: data)),
                      const SizedBox(width: _gap),
                      Expanded(child: _MusclePanel(data: data)),
                    ],
                  ),
                ),
              const SizedBox(height: _gap),
              const _FocusPanel(),
              const SizedBox(height: _gap),
              KeyedSubtree(
                key: _divisionKey,
                child: const _DivisionPanel(key: Key('divisionPanel')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.medals});

  final int medals;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        const AssetSlot(AssetSlotName.logo),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.appName.toUpperCase(),
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    letterSpacing: -0.5,
                    height: 1.1,
                  ),
                ),
                Text(
                  l.appMarks,
                  maxLines: 1,
                  style: t.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        MedalBalancePill(balance: medals),
        const SizedBox(width: AppSpacing.sm),
        Semantics(
          button: true,
          label: l.settings,
          onTap: () => context.push('/settings'),
          excludeSemantics: true,
          child: Tooltip(
            message: l.settings,
            child: GestureDetector(
              onTap: () => context.push('/settings'),
              child: const NeonFrame(
                radius: 10,
                glowAlpha: 0.25,
                child: SizedBox.square(
                  dimension: 42,
                  child: Icon(Icons.settings, size: 24),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.data, required this.onInfo});

  final HomeData data;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width * 0.36;
    final div = data.division;
    final color = AppColors.division(div);
    final next = data.nextDivision;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: width,
          height: 210,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.control),
                child: AssetSlot(AssetSlotName.heroBackground, width: width),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AssetSlot(AssetSlotName.character, width: width * 0.8),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: NeonFrame(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          l.homeOverall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Semantics(
                        button: true,
                        label: l.divisionSystem,
                        onTap: onInfo,
                        excludeSemantics: true,
                        child: Tooltip(
                          message: l.divisionSystem,
                          child: GestureDetector(
                            onTap: onInfo,
                            behavior: HitTestBehavior.opaque,
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                Icons.info_outline,
                                size: 16,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${data.stats.overall}',
                            maxLines: 1,
                            style: t.displayLarge,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DivisionBadge(div, dimension: 64),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 70),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                divisionName(l, div),
                                maxLines: 1,
                                style: t.titleSmall?.copyWith(
                                  color: color,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (next != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l.nextDivisionLabel(divisionName(l, next), next.minScore),
                      maxLines: 2,
                      style: t.labelMedium,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  NeonProgressBar(value: data.divisionProgress),
                  if (next != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        l.pointsLeft(data.pointsLeft),
                        style: t.labelMedium?.copyWith(
                          color: AppColors.medalGold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WeekRow extends StatelessWidget {
  const _WeekRow({required this.done});

  final Set<int> done;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final days = [
      l.dayMon,
      l.dayTue,
      l.dayWed,
      l.dayThu,
      l.dayFri,
      l.daySat,
      l.daySun,
    ];
    return NeonFrame(
      glowAlpha: 0.22,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_month, size: 20),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l.thisWeek,
                          maxLines: 2,
                          style: t.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text.rich(
                    TextSpan(
                      text: '${done.length}/7',
                      style: t.headlineSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w900,
                      ),
                      children: [
                        TextSpan(
                          text: ' ${l.daysSuffix}',
                          style: t.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 7,
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            days[i],
                            maxLines: 1,
                            style: t.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _DayDot(done: done.contains(i)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: done ? AppColors.primary : AppColors.outline,
        width: 1.5,
      ),
      boxShadow: done ? neonGlow(AppColors.primary, alpha: 0.3) : null,
    ),
    child: SizedBox.square(
      dimension: 22,
      child: done
          ? const Icon(Icons.check, size: 14, color: AppColors.primary)
          : null,
    ),
  );
}

class _StatsPanel extends StatelessWidget {
  const _StatsPanel({required this.data});

  final HomeData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = data.stats;
    final cards = [
      (Icons.fitness_center, l.strength, s.strength, 'strength'),
      (Icons.favorite_border, l.cardio, s.cardio, 'cardio'),
      (Icons.directions_run, l.endurance, s.endurance, 'endurance'),
      (Icons.calendar_month, l.consistency, s.consistency, 'consistency'),
      (Icons.bar_chart, l.volume, s.volume, 'volume'),
      (Icons.balance, l.muscleBalance, s.muscleBalance, 'muscleBalance'),
    ];
    final cols = _bigText(context) ? 2 : 3;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.5);
    final cardHeight = (cols == 3 ? 82 : 84) * scale.toDouble();
    const gap = 6.0;
    return PanelCard(
      icon: Icons.fitness_center,
      title: l.yourStats,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      child: Column(
        children: [
          for (var r = 0; r < cards.length; r += cols) ...[
            if (r > 0) const SizedBox(height: gap),
            Row(
              children: [
                for (var c = 0; c < cols; c++) ...[
                  if (c > 0) const SizedBox(width: gap),
                  Expanded(
                    child: SizedBox(
                      height: cardHeight,
                      child: StatCard(
                        icon: cards[r + c].$1,
                        name: cards[r + c].$2,
                        score: cards[r + c].$3,
                        division: Division.fromScore(cards[r + c].$3),
                        onTap: () => context.push('/stat/${cards[r + c].$4}'),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RecentPanel extends StatelessWidget {
  const _RecentPanel({required this.data});

  final HomeData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final name = Localizations.localeOf(context).languageCode == 'ko'
        ? data.recentWorkoutName.ko
        : data.recentWorkoutName.en;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.go('/log'),
        child: PanelCard(
          icon: Icons.assignment_outlined,
          title: l.recentWorkout,
          trailing: const Icon(Icons.chevron_right, size: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AssetSlot(AssetSlotName.dumbbell),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          style: t.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          l.today,
                          style: t.labelMedium?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                data.recentWorkoutMuscles.map((m) => _muscle(l, m)).join(' · '),
                style: t.bodySmall?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MusclePanel extends StatelessWidget {
  const _MusclePanel({required this.data});

  final HomeData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    Widget group(
      IconData icon,
      Color color,
      String title,
      List<MuscleGroup> ms,
      ChipStatus status,
    ) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  style: t.labelLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final m in ms)
                StatusChip(label: _muscle(l, m), status: status),
            ],
          ),
        ],
      );
    }

    return PanelCard(
      icon: Icons.accessibility_new,
      title: l.muscleActivity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          group(
            Icons.check_circle_outline,
            AppColors.primary,
            l.trainedCount(data.trained.length),
            data.trained,
            ChipStatus.trained,
          ),
          const SizedBox(height: AppSpacing.sm),
          group(
            Icons.cancel_outlined,
            AppColors.warning,
            l.missedCount(data.missed.length),
            data.missed,
            ChipStatus.missed,
          ),
        ],
      ),
    );
  }
}

class _FocusPanel extends StatelessWidget {
  const _FocusPanel();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push('/ai-coach'),
        child: PanelCard(
          icon: Icons.track_changes,
          title: l.suggestedFocus,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.focusHeadline,
                      style: t.headlineMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(l.focusBody, style: t.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const AssetSlot(AssetSlotName.focusIllustration),
            ],
          ),
        ),
      ),
    );
  }
}

class _DivisionPanel extends StatelessWidget {
  const _DivisionPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cols = _bigText(context) ? 4 : 8;
    Widget cell(Division d) {
      final max = d.maxScore;
      return Column(
        children: [
          DivisionBadge(d, dimension: cols == 8 ? 38 : 52),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              divisionName(l, d),
              maxLines: 1,
              style: t.labelSmall?.copyWith(
                color: AppColors.division(d),
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              max == null ? '${d.minScore}+' : '${d.minScore}–$max',
              maxLines: 1,
              style: t.labelSmall?.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    }

    const divs = Division.values;
    return PanelCard(
      icon: Icons.emoji_events_outlined,
      title: l.divisionSystem,
      titleSuffix: l.divisionSystemNote,
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
      child: Column(
        children: [
          for (var r = 0; r < divs.length; r += cols) ...[
            if (r > 0) const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                for (var c = 0; c < cols; c++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: cell(divs[r + c]),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
