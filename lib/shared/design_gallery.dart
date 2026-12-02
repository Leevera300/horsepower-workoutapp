import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/asset_slot.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:horsepower/shared/language_toggle.dart';
import 'package:horsepower/shared/medal_balance_pill.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/neon_progress_bar.dart';
import 'package:horsepower/shared/neon_tab_bar.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
import 'package:horsepower/shared/stat_card.dart';
import 'package:horsepower/shared/status_chip.dart';
import 'package:material_ui/material_ui.dart';

/// Debug-only (route is behind kDebugMode). Section captions are Dart class
/// names and numbers are sample data; every other word comes from ARB.
class DesignGallery extends StatefulWidget {
  const DesignGallery({super.key});

  @override
  State<DesignGallery> createState() => _DesignGalleryState();
}

class _DesignGalleryState extends State<DesignGallery> {
  String _tabs3 = 'overview';
  String _tabs2 = 'workout';
  int _bar = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final caption = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: AppColors.textMuted);
    Widget section(String name, Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: caption),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
    const gap = SizedBox(height: AppSpacing.sm);
    return Scaffold(
      appBar: AppBar(title: Text(l.designGallery)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.xl),
            child: LanguageToggle(),
          ),
          section(
            'PanelCard',
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PanelCard(child: Text(l.strength)),
                gap,
                PanelCard(
                  accent: AppColors.secondary,
                  icon: Icons.bolt,
                  title: l.overall,
                  child: Text(l.cardio),
                ),
                gap,
                PanelCard(
                  icon: Icons.bar_chart,
                  title: l.strength,
                  child: Text(l.cardio),
                ),
                gap,
                PanelCard(
                  icon: Icons.emoji_events,
                  title: l.medals,
                  accent: AppColors.medalGold,
                  child: Text(l.cardio),
                ),
              ],
            ),
          ),
          section(
            'StatCard',
            LayoutBuilder(
              builder: (context, box) => Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final (icon, name, score, d) in [
                    (Icons.fitness_center, l.strength, 86, Division.platinum),
                    (Icons.favorite_border, l.cardio, 61, Division.gold),
                    (Icons.calendar_month, l.consistency, 72, Division.gold),
                    (Icons.bar_chart, l.muscleBalance, 39, Division.bronze),
                    (Icons.bar_chart, l.volume, 48, Division.silver),
                    (Icons.bar_chart, l.endurance, 15, Division.rookie),
                    (Icons.bar_chart, l.endurance, 105, Division.diamond),
                    (Icons.bar_chart, l.endurance, 130, Division.elite),
                    (Icons.bar_chart, l.endurance, 155, Division.legend),
                  ])
                    SizedBox(
                      width: (box.maxWidth - 2 * AppSpacing.sm - 1) / 3,
                      height: 82,
                      child: StatCard(
                        icon: icon,
                        name: name,
                        score: score,
                        division: d,
                      ),
                    ),
                ],
              ),
            ),
          ),
          section(
            'DivisionBadge',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [for (final d in Division.values) DivisionBadge(d)],
                ),
                gap,
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    for (final d in Division.values)
                      DivisionBadge(d, size: DivisionBadgeSize.large),
                  ],
                ),
              ],
            ),
          ),
          section(
            'NeonButton',
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NeonButton(
                  label: l.logWorkout,
                  icon: Icons.check,
                  onPressed: () {},
                ),
                gap,
                NeonButton(label: l.finish, onPressed: () {}),
                gap,
                NeonButton(label: l.logWorkout, icon: Icons.check),
                gap,
                NeonButton(label: l.finish),
              ],
            ),
          ),
          section(
            'NeonOutlinedButton',
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NeonOutlinedButton(
                  label: l.running,
                  icon: Icons.directions_run,
                  onPressed: () {},
                ),
                gap,
                NeonOutlinedButton(label: l.finish, onPressed: () {}),
                gap,
                NeonOutlinedButton(label: l.finish),
              ],
            ),
          ),
          section(
            'SegmentedTabs',
            Column(
              children: [
                SegmentedTabs<String>(
                  options: [
                    ('overview', l.overview),
                    ('progress', l.progress),
                    ('prs', l.prs),
                  ],
                  selected: _tabs3,
                  onChanged: (v) => setState(() => _tabs3 = v),
                ),
                gap,
                SegmentedTabs<String>(
                  options: [('workout', l.workoutTab), ('running', l.running)],
                  selected: _tabs2,
                  onChanged: (v) => setState(() => _tabs2 = v),
                ),
              ],
            ),
          ),
          section(
            'StatusChip',
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                StatusChip(label: l.chest, status: ChipStatus.trained),
                StatusChip(label: l.hamstrings, status: ChipStatus.missed),
                StatusChip(label: l.core, status: ChipStatus.neutral),
              ],
            ),
          ),
          section(
            'NeonProgressBar',
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final v in [0.0, 0.65, 1.0]) ...[
                  NeonProgressBar(value: v),
                  gap,
                ],
                Text(l.nextDivision),
              ],
            ),
          ),
          section(
            'MedalBalancePill',
            const Wrap(
              spacing: AppSpacing.sm,
              children: [
                MedalBalancePill(balance: 0),
                MedalBalancePill(balance: 1240),
              ],
            ),
          ),
          section(
            'AssetSlot',
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final slot in AssetSlotName.values)
                  AssetSlot(
                    slot,
                    width: slot.width / 1.5,
                    height: slot.height / 1.5,
                  ),
              ],
            ),
          ),
          section(
            'NeonTabBar',
            NeonTabBar(
              selectedIndex: _bar,
              onSelected: (i) => setState(() => _bar = i),
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home),
                  label: l.tabHome,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.fitness_center),
                  label: l.tabLog,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.bar_chart),
                  label: l.stats,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.emoji_events_outlined),
                  label: l.rankings,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.person_outline),
                  label: l.character,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
