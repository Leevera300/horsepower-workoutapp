import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/shop_service.dart';
import 'package:horsepower/domain/calendar.dart';
import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/home/home_data.dart';
import 'package:horsepower/features/log/planned_workout.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/asset_slot.dart';
import 'package:horsepower/shared/character_stage.dart';
import 'package:horsepower/shared/data_gate.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:horsepower/shared/focus_text.dart';
import 'package:horsepower/shared/medal_balance_pill.dart';
import 'package:horsepower/shared/muscle_name.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:horsepower/shared/neon_progress_bar.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/stat_card.dart';
import 'package:horsepower/shared/status_chip.dart';
import 'package:horsepower/shared/whole_words.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';

/// Large text or narrow screens rearrange the denser sections.
bool _bigText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > 1.15;

/// The English mockup uses a roomier arrangement than the Korean one.
bool _roomy(BuildContext c) =>
    _bigText(c) || Localizations.localeOf(c).languageCode != 'ko';

/// Hangul wraps between syllables; joiners inside each word keep words whole.
String keepAll(String s) => s.splitMapJoin(
  RegExp(r'\s+'),
  onMatch: (m) => m[0]!,
  onNonMatch: (w) => w.characters.join('\u2060'),
);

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
    final stack = _roomy(context);
    return ColoredBox(
      key: const Key('home'),
      color: AppColors.bg,
      child: DataGate(
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              _hPad,
              AppSpacing.sm,
              _hPad,
              _gap,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(medals: data.medals),
                const SizedBox(height: _gap),
                if (data.recentWorkoutId == null) ...[
                  const _WelcomePanel(),
                  const SizedBox(height: _gap),
                ],
                _Hero(
                  data: data,
                  equipped: ref.watch(wardrobeProvider).equipped,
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
                  // IntrinsicHeight rejects LayoutBuilder, so measure out here.
                  LayoutBuilder(
                    builder: (context, box) {
                      final panelW = (box.maxWidth - _gap) * 2 / 5;
                      final textW =
                          panelW -
                          2 * AppSpacing.md -
                          AssetSlotName.dumbbell.width -
                          AppSpacing.sm;
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 2,
                              child: _RecentPanel(
                                data: data,
                                expand: true,
                                stacked: textW < _recentTextMinWidth,
                              ),
                            ),
                            const SizedBox(width: _gap),
                            Expanded(flex: 3, child: _MusclePanel(data: data)),
                          ],
                        ),
                      );
                    },
                  ),
                const SizedBox(height: _gap),
                _FocusPanel(first: data.recentWorkoutId == null),
                const SizedBox(height: _gap),
                KeyedSubtree(
                  key: _divisionKey,
                  child: const _DivisionPanel(key: Key('divisionPanel')),
                ),
              ],
            ),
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
              behavior: HitTestBehavior.opaque,
              onTap: () => context.push('/settings'),
              child: const SizedBox.square(
                dimension: 44,
                child: NeonFrame(
                  radius: 10,
                  glowAlpha: 0.25,
                  child: Center(child: Icon(Icons.settings, size: 24)),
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
  const _Hero({
    required this.data,
    required this.equipped,
    required this.onInfo,
  });

  final Map<CharacterSlot, CharacterItem> equipped;

  final HomeData data;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width * 0.36;
    // Taller on a tablet, where the head would not fit.
    final height = (width * 1.2 + 24).clamp(210.0, 320.0);
    final div = data.division;
    final color = AppColors.division(div);
    final next = data.nextDivision;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CharacterStage(
          equipped,
          key: const Key('homeStage'),
          width: width,
          height: height,
          characterHeight: math.min(width * 1.2, height - 24),
          feet: 8,
          badgeSize: 32,
          // The mockup's hero has no outline of its own.
          alwaysFramed: false,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: NeonFrame(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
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
                            child: const SizedBox.square(
                              dimension: 44,
                              child: Icon(
                                Icons.info_outline,
                                size: 18,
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
              flex: 5,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.calendar_month, size: 20),
                    const SizedBox(width: 6),
                    Text(
                      l.thisWeek,
                      maxLines: 1,
                      style: t.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 6),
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
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 6,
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
    // Three across need room for the longest Korean name.
    final cols = _roomy(context) || MediaQuery.sizeOf(context).width < 375
        ? 2
        : 3;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.5);
    final cardHeight = (cols == 3 ? 82 : 92) * scale.toDouble();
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

// Min text column (pt) beside the thumbnail: 375 pt phones get 52, 390 get 58.
const _recentTextMinWidth = 55.0;

class _RecentPanel extends ConsumerWidget {
  const _RecentPanel({
    required this.data,
    this.expand = false,
    this.stacked = false,
  });

  final HomeData data;
  final bool expand;

  /// Thumbnail above the text instead of beside it.
  final bool stacked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    String k(String s) => ko ? keepAll(s) : s;
    final id = data.recentWorkoutId;
    final muted = t.labelMedium?.copyWith(color: AppColors.textMuted);
    void open() =>
        id == null ? context.go('/log') : context.push('/workout/$id');

    Widget content() {
      if (id == null) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(k(l.noWorkoutsYet), style: t.bodyMedium),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              key: const Key('homeLogWorkout'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              ),
              onPressed: () => context.go('/log'),
              child: Text(k(l.logWorkout), textAlign: TextAlign.center),
            ),
          ],
        );
      }
      final typed = ko ? data.recentWorkoutName.ko : data.recentWorkoutName.en;
      // The name is optional in the log.
      final name = typed.trim().isNotEmpty
          ? typed
          : data.recentVolumeKg > 0 || data.recentDistanceKm == 0
          ? l.strengthWorkout
          : l.runningWorkout;
      final date = data.recentWorkoutDate;
      final today = ref.watch(todayProvider);
      final amount = data.recentVolumeKg > 0
          ? formatVolume(l, data.recentVolumeKg)
          : data.recentDistanceKm > 0
          ? formatKm(l, data.recentDistanceKm)
          : null;
      return Flex(
        direction: stacked ? Axis.vertical : Axis.horizontal,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AssetSlot(AssetSlotName.dumbbell),
          SizedBox(
            width: stacked ? 0 : AppSpacing.sm,
            height: stacked ? AppSpacing.sm : 0,
          ),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WholeWords(
                  minScale: 0.6,
                  Text(
                    k(name),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                  ),
                ),
                Text(
                  data.recentWorkoutMuscles
                      .map((m) => k(muscleName(l, m)))
                      // NBSP: no line starts with the dot.
                      .join('\u00A0· '),
                  style: t.bodySmall?.copyWith(color: AppColors.textMuted),
                ),
                if (date != null)
                  Text(
                    // Tomorrow's is today's too, after flying west.
                    !date.isBefore(today)
                        ? l.today
                        : date == addDays(today, -1)
                        ? l.homeYesterday
                        : formatShortDay(context, date, thisYear: today.year),
                    style: muted,
                  ),
                if (amount != null) Text(amount, style: muted),
              ],
            ),
          ),
        ],
      );
    }

    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: open,
        child: PanelCard(
          icon: Icons.assignment_outlined,
          title: l.recentWorkout,
          trailing: const Icon(Icons.chevron_right, size: 22),
          expand: expand,
          child: Align(alignment: Alignment.centerLeft, child: content()),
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
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    maxLines: 1,
                    style: t.labelLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (ms.isEmpty)
            Text(
              l.noneYet,
              style: t.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final m in ms)
                StatusChip(label: muscleName(l, m), status: status),
            ],
          ),
        ],
      );
    }

    final trained = group(
      Icons.check_circle_outline,
      AppColors.primary,
      l.trainedCount(data.trained.length),
      data.trained,
      ChipStatus.trained,
    );
    // Nobody misses anything before their first workout.
    final first = data.recentWorkoutId == null;
    final missed = group(
      first ? Icons.radio_button_unchecked : Icons.cancel_outlined,
      first ? AppColors.textMuted : AppColors.warning,
      first ? l.notTrainedYet : l.missedCount(data.missed.length),
      data.missed,
      first ? ChipStatus.neutral : ChipStatus.missed,
    );
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push('/muscle-map'),
        child: PanelCard(
          icon: Icons.accessibility_new,
          title: l.muscleActivity,
          trailing: const Icon(Icons.chevron_right, size: 22),
          child: _bigText(context)
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    trained,
                    const SizedBox(height: AppSpacing.sm),
                    missed,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: trained),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: missed),
                  ],
                ),
        ),
      ),
    );
  }
}

/// What a new user should do first.
class _WelcomePanel extends ConsumerWidget {
  const _WelcomePanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    return PanelCard(
      key: const Key('homeWelcome'),
      icon: Icons.waving_hand_outlined,
      title: l.homeWelcomeTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(ko ? keepAll(l.homeWelcomeBody) : l.homeWelcomeBody),
          const SizedBox(height: AppSpacing.md),
          NeonButton(
            icon: Icons.add,
            label: l.logWorkout,
            onPressed: () => context.go('/log'),
          ),
        ],
      ),
    );
  }
}

class _FocusPanel extends ConsumerWidget {
  const _FocusPanel({required this.first});

  /// True before the first workout.
  final bool first;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suggestion = ref.watch(suggestionProvider);
    final l = AppLocalizations.of(context);
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    String k(String s) => ko ? keepAll(s) : s;
    final t = Theme.of(context).textTheme;
    final headline = focusTitle(l, suggestion.focus);
    final body = focusBody(l, suggestion, first: first);
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push('/ai-coach'),
        child: PanelCard(
          icon: Icons.track_changes,
          title: l.suggestedFocus,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          k(headline),
                          style: t.headlineMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(k(body), style: t.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const AssetSlot(AssetSlotName.focusIllustration),
                ],
              ),
              if (suggestion.exerciseIds.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                NeonOutlinedButton(
                  key: const Key('homeStartSuggested'),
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

class _DivisionPanel extends StatelessWidget {
  const _DivisionPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final cols = _bigText(context) ? 4 : 8;
    Widget cell(Division d, double nameSize, double rangeSize) {
      final max = d.maxScore;
      return Column(
        children: [
          DivisionBadge(d, dimension: cols == 8 ? 38 : 52),
          const SizedBox(height: 4),
          Text(
            divisionName(l, d),
            maxLines: 1,
            softWrap: false,
            style: t.labelSmall?.copyWith(
              color: AppColors.division(d),
              fontSize: nameSize,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            max == null ? '${d.minScore}+' : '${d.minScore}–$max',
            maxLines: 1,
            softWrap: false,
            style: t.labelSmall?.copyWith(
              fontSize: rangeSize,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    }

    const divs = Division.values;
    return LayoutBuilder(
      builder: (context, box) {
        // Panel padding 6 + cell padding 2 on both sides.
        final cellWidth = (box.maxWidth - 12) / cols - 4;
        final names = [for (final d in divs) divisionName(l, d)];
        final ranges = [
          for (final d in divs)
            if (d.maxScore == null)
              '${d.minScore}+'
            else
              '${d.minScore}–${d.maxScore}',
        ];
        final nameSize = _fitSize(context, names, cellWidth, FontWeight.w800);
        final rangeSize = _fitSize(context, ranges, cellWidth, FontWeight.w700);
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
                          child: cell(divs[r + c], nameSize, rangeSize),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// One size for every label: 10 unless the widest would not fit the cell.
double _fitSize(
  BuildContext context,
  List<String> labels,
  double width,
  FontWeight w,
) {
  final t = Theme.of(context).textTheme;
  var widest = 1.0;
  for (final s in labels) {
    final p = TextPainter(
      text: TextSpan(
        text: s,
        style: t.labelSmall?.copyWith(fontSize: 10, fontWeight: w),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    widest = math.max(widest, p.width);
  }
  return math.min(10, 10 * width / widest);
}
