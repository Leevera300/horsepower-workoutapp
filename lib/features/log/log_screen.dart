import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/features/log/sample_log_data.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/muscle_name.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
import 'package:horsepower/shared/status_chip.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

enum LogTab { workout, running }

class LogScreen extends ConsumerStatefulWidget {
  const LogScreen({super.key});

  @override
  ConsumerState<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends ConsumerState<LogScreen> {
  // One name and one notes field serve both tabs so typing survives a switch.
  final _name = TextEditingController();
  final _notes = TextEditingController();
  LogTab _tab = LogTab.workout;
  bool? _seededKo; // language of the sample text last put in the fields

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // shortcut: fields follow the language, not provider changes (sample data
    // is constant); replace this seeding when real data arrives (#14).
    final data = ref.read(logDataProvider);
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    if (_seededKo == ko) return;
    // Re-seed only fields still holding the previous sample; typed text stays.
    void seed(TextEditingController c, ({String en, String ko}) b) {
      final prev = _seededKo == null ? null : (_seededKo! ? b.ko : b.en);
      if (prev == null || c.text == prev) c.text = ko ? b.ko : b.en;
    }

    seed(_name, data.workoutName);
    seed(_notes, data.notes);
    _seededKo = ko;
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final data = ref.watch(logDataProvider);
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    final workout = _tab == LogTab.workout;
    const gap = SizedBox(height: AppSpacing.md);
    return ColoredBox(
      key: const Key('log'),
      color: AppColors.bg,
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
              const _Header(),
              gap,
              SegmentedTabs<LogTab>(
                options: [
                  (LogTab.workout, l.workoutTab),
                  (LogTab.running, l.running),
                ],
                icons: const [Icons.fitness_center, Icons.directions_run],
                selected: _tab,
                onChanged: (t) => setState(() => _tab = t),
              ),
              gap,
              _LabeledRow(
                icon: Icons.calendar_today,
                label: l.date,
                child: NeonFrame(
                  radius: AppRadius.control,
                  strokeWidth: 1,
                  glow: false,
                  accent: AppColors.outline,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            DateFormat(
                              'yyyy-MM-dd (E)',
                              Localizations.localeOf(context).toLanguageTag(),
                            ).format(data.date),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(Icons.expand_more, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
              gap,
              _LabeledRow(
                icon: Icons.edit_outlined,
                label: l.workoutName,
                child: TextField(controller: _name, decoration: _field),
              ),
              gap,
              Row(
                children: [
                  const Icon(Icons.notes, size: 18, color: AppColors.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(l.notesOptional)),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _notes,
                minLines: 2,
                maxLines: 4,
                decoration: _field,
              ),
              gap,
              if (workout) ...[
                Text(l.muscles),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final m in data.muscles)
                      StatusChip(
                        label: muscleName(l, m),
                        status: ChipStatus.neutral,
                      ),
                  ],
                ),
                gap,
                PanelCard(
                  icon: Icons.fitness_center,
                  title: ko ? data.exerciseName.ko : data.exerciseName.en,
                  trailing: IconButton(
                    icon: const Icon(Icons.more_horiz),
                    tooltip: l.exerciseMenu,
                    onPressed: () {},
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SetTable(sets: data.sets),
                      const SizedBox(height: AppSpacing.sm),
                      NeonOutlinedButton(
                        icon: Icons.add,
                        label: l.addSet,
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
                gap,
                NeonOutlinedButton(
                  icon: Icons.add,
                  label: l.addExercise,
                  onPressed: () {},
                ),
              ] else ...[
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _MetricCard(
                          icon: Icons.route,
                          label: l.distance,
                          value: l.kmValue(data.runDistanceKm),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _MetricCard(
                          icon: Icons.timer_outlined,
                          label: l.duration,
                          value: _hms(data.runDuration),
                        ),
                      ),
                    ],
                  ),
                ),
                gap,
                PanelCard(
                  icon: Icons.directions_run,
                  title: l.averagePace,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.paceValue(_ms(data.runPace)),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          '${l.kmValue(data.runDistanceKm)} / '
                          '${_hms(data.runDuration)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              gap,
              NeonButton(
                icon: Icons.check,
                label: l.saveWorkout,
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// H:MM:SS, e.g. 0:30:00.
String _hms(Duration d) =>
    '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}:'
    '${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// M:SS, e.g. 6:00.
String _ms(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

final _field = InputDecoration(
  filled: true,
  fillColor: AppColors.panel,
  isDense: true,
  border: _border,
  enabledBorder: _border,
  focusedBorder: _border.copyWith(
    borderSide: const BorderSide(color: AppColors.primary),
  ),
);

final _border = OutlineInputBorder(
  borderRadius: BorderRadius.circular(AppRadius.control),
  borderSide: const BorderSide(color: AppColors.outline),
);

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/dashboard'),
        ),
        Expanded(
          child: Text(
            l.logWorkoutTitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.calendar_month_outlined),
          tooltip: l.calendar,
          onPressed: () {},
        ),
      ],
    );
  }
}

class _LabeledRow extends StatelessWidget {
  const _LabeledRow({
    required this.icon,
    required this.label,
    required this.child,
  });

  final IconData icon;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(flex: 3, child: child),
      ],
    );
  }
}

class _SetTable extends StatelessWidget {
  const _SetTable({required this.sets});

  final List<({double kg, int reps, bool done})> sets;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const muted = TextStyle(color: AppColors.textMuted);
    Widget cell(Widget w, int flex) => Expanded(flex: flex, child: w);
    Widget txt(String s, {TextStyle? style}) => Text(
      s,
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    return Column(
      children: [
        Row(
          children: [
            cell(txt(l.setColumn, style: muted), 2),
            cell(txt(l.weightColumn, style: muted), 3),
            cell(txt(l.reps, style: muted), 2),
            cell(const SizedBox(), 2),
          ],
        ),
        for (var i = 0; i < sets.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Row(
              children: [
                cell(txt('${i + 1}'), 2),
                cell(txt(l.kgValue(sets[i].kg)), 3),
                cell(txt('${sets[i].reps}'), 2),
                cell(
                  sets[i].done
                      ? Semantics(
                          label: l.setDone,
                          child: const Icon(
                            Icons.check_circle,
                            color: AppColors.primary,
                            size: 22,
                          ),
                        )
                      : const SizedBox(),
                  2,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return NeonFrame(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
