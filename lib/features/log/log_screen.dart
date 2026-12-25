import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/preferences.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/data/workout_service.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/stats/formulas.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/log/exercise_panel.dart';
import 'package:horsepower/features/log/exercise_sheet.dart';
import 'package:horsepower/features/log/form_fields.dart';
import 'package:horsepower/features/log/log_draft.dart';
import 'package:horsepower/features/log/planned_workout.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/muscle_name.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
import 'package:horsepower/shared/status_chip.dart';
import 'package:horsepower/shared/units.dart';
import 'package:horsepower/shared/whole_words.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

enum LogTab { workout, running }

/// The Log tab: a new workout.
class LogScreen extends StatelessWidget {
  const LogScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(key: Key('log'), color: AppColors.bg, child: _Form());
}

/// The same form for a saved workout.
class WorkoutEditScreen extends ConsumerWidget {
  const WorkoutEditScreen(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final all = ref.watch(workoutsProvider).value;
    final workout = all?.where((w) => w.id == id).firstOrNull;
    return Scaffold(
      appBar: workout == null ? AppBar(title: Text(l.logEditTitle)) : null,
      body: workout != null
          ? _Form(workout: workout, key: ValueKey(id))
          : all == null
          ? const SizedBox()
          : Center(child: Text(l.historyNotFound)),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({this.workout, super.key});

  /// Null for a new workout.
  final Workout? workout;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late WorkoutDraft _draft = _firstDraft();
  late final String _initial;
  late LogTab _tab;

  /// Errors show only after a try to save.
  bool _tried = false;
  bool _saving = false;
  bool _saved = false;
  final _scroll = ScrollController();

  bool get _editing => widget.workout != null;
  bool get _dirty => !_saved && _draft.signature != _initial;

  /// The saved workout, or what was typed before the app closed.
  WorkoutDraft _firstDraft() {
    final units = ref.read(unitsProvider);
    if (_editing) return WorkoutDraft(widget.workout, units);
    final json = ref.read(draftStoreProvider).read();
    return (json == null
            ? null
            : WorkoutDraft.restore(json, units, ref.read(todayProvider))) ??
        WorkoutDraft(null, units);
  }

  @override
  void initState() {
    super.initState();
    _initial = _editing
        ? _draft.signature
        : WorkoutDraft(null, _draft.units).signature;
    if (!_editing) {
      ref.listenManual(plannedWorkoutProvider, (_, planned) {
        if (planned == null) return;
        // Not while other widgets are building.
        WidgetsBinding.instance.addPostFrameCallback((_) => _start(planned));
      }, fireImmediately: true);
    }
    ref.listenManual(unitsProvider, (_, units) {
      setState(() => _draft.useUnits(units));
      _store();
    });
    // A run alone opens on its own tab.
    _tab = _draft.hasRunInput && !_draft.hasStrengthInput
        ? LogTab.running
        : LogTab.workout;
  }

  @override
  void dispose() {
    _draft.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _changed() {
    setState(() {});
    _store();
  }

  void _store() {
    if (_editing) return;
    final today = ref.read(todayProvider);
    unawaited(
      ref.read(draftStoreProvider).write(_dirty ? _draft.toJson(today) : null),
    );
  }

  /// Swaps the whole form.
  void _replace(WorkoutDraft next) {
    final old = _draft;
    setState(() {
      _draft = next;
      _tab = LogTab.workout;
      _tried = false;
      _saving = false;
    });
    _store();
    // After the fields have moved to the new controllers.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Fills the form with a workout chosen on another screen.
  Future<void> _start(Workout planned) async {
    if (!mounted) return;
    ref.read(plannedWorkoutProvider.notifier).plan(null);
    final l = AppLocalizations.of(context);
    if (_dirty &&
        !await _confirm(l.logReplaceTitle, l.logReplaceBody, l.logReplace)) {
      return;
    }
    if (!mounted) return;
    _replace(WorkoutDraft.planned(planned, ref.read(unitsProvider)));
    if (_draft.exercises.isEmpty) setState(() => _tab = LogTab.running);
  }

  Future<void> _clear() async {
    final l = AppLocalizations.of(context);
    if (await _confirm(l.logClearTitle, l.logClearBody, l.logClear) &&
        mounted) {
      _replace(WorkoutDraft(null, ref.read(unitsProvider)));
    }
  }

  Future<bool> _confirm(String title, String body, String yes) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.panelRaised,
          scrollable: true,
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(AppLocalizations.of(context).logKeepEditing),
            ),
            TextButton(
              key: const Key('logConfirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(yes),
            ),
          ],
        ),
      ) ??
      false;

  /// Named after what was trained.
  String _defaultName(AppLocalizations l, List<WorkoutExercise> exercises) {
    final categories = {
      for (final e in exercises) ?exerciseById(e.exerciseId)?.category,
    };
    // Core work and a warm-up run do not change what the day was.
    final main = categories.difference({
      ExerciseCategory.core,
      ExerciseCategory.cardio,
    });
    if (main.length == 1) {
      return switch (main.single) {
        ExerciseCategory.push => l.logPushDay,
        ExerciseCategory.pull => l.logPullDay,
        ExerciseCategory.legs => l.logLegDay,
        _ => l.logDefaultName,
      };
    }
    return categories.length == 1 &&
            categories.single == ExerciseCategory.cardio
        ? l.logCardioDay
        : l.logDefaultName;
  }

  Future<void> _pickDate() async {
    final today = refreshToday(ref);
    final current = _draft.date ?? today;
    // The picker works in local dates; workouts in date-only UTC.
    DateTime local(DateTime d) => DateTime(d.year, d.month, d.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: local(current.isAfter(today) ? today : current),
      firstDate: DateTime(2000),
      lastDate: local(today),
      currentDate: local(today),
    );
    if (picked == null || !mounted) return;
    _draft.date = DateTime.utc(picked.year, picked.month, picked.day);
    _changed();
  }

  Future<void> _addExercise() async {
    final id = await pickExercise(context);
    if (id == null || !mounted) return;
    _draft.exercises.add(ExerciseDraft(id));
    _changed();
  }

  /// In a long workout the message can be far from the save button.
  void _showFirstError() {
    if (!mounted) return;
    Element? first;
    void visit(Element e) {
      if (first != null) return;
      if (e.widget is FormError) {
        first = e;
      } else {
        e.visitChildren(visit);
      }
    }

    context.visitChildElements(visit);
    if (first case final e?) {
      Scrollable.ensureVisible(
        e,
        alignment: 0.4,
        duration: const Duration(milliseconds: 250),
      );
    }
  }

  /// What is filled in but would not be saved, or null.
  String? _unticked(AppLocalizations l) {
    final sets = _draft.untickedSets;
    final parts = [
      if (sets > 0) l.logUnticked(sets),
      if (_draft.untickedRun) l.logRunNotTicked,
    ];
    return parts.isEmpty ? null : parts.join(' ');
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final l = AppLocalizations.of(context);
    final read = _draft.read();
    final runBad = read.runDistance != null || read.runTime != null;
    if (read.errors.isNotEmpty || runBad || read.exercises.isEmpty) {
      setState(() {
        _tried = true;
        // Show the tab that has the problem.
        if (read.errors.isNotEmpty) {
          _tab = LogTab.workout;
        } else if (runBad) {
          _tab = LogTab.running;
        }
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _showFirstError());
      return;
    }
    final unticked = _unticked(l);
    if (unticked != null &&
        !await _confirm(
          _draft.untickedSets > 0
              ? l.logSaveTickedTitle
              : l.logSaveWithoutRunTitle,
          unticked,
          l.logSaveTicked,
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => _saving = true);
    final typed = _draft.name.text.trim();
    final workout = Workout(
      id: widget.workout?.id ?? const Uuid().v4(),
      name: typed.isEmpty ? _defaultName(l, read.exercises) : typed,
      date: _draft.date ?? refreshToday(ref),
      // Replaced by the stored values for an edit.
      createdAt: DateTime.now().toUtc(),
      notes: _draft.notes.text.trim(),
      exercises: read.exercises,
    );
    try {
      final summary = await ref.read(workoutServiceProvider).save(workout);
      if (!mounted) return;
      ref.read(lastSummaryProvider.notifier).show(summary);
    } on Object catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.logSaveFailed)));
      return;
    }
    if (_editing) {
      setState(() => _saved = true);
      context.pushReplacement('/workout-summary');
      return;
    }
    _replace(WorkoutDraft(null, _draft.units));
    await context.push('/workout-summary');
  }

  Future<void> _confirmDiscard() async {
    final l = AppLocalizations.of(context);
    if (await _confirm(l.logDiscardTitle, l.logDiscardBody, l.logDiscard) &&
        mounted) {
      setState(() => _saved = true);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final today = ref.watch(todayProvider);
    final date = _draft.date ?? today;
    final read = _draft.read();
    final nothing =
        _tried &&
        read.exercises.isEmpty &&
        read.errors.isEmpty &&
        read.runDistance == null &&
        read.runTime == null;
    final errors = _tried ? read.errors : const <Object, InputError>{};
    const gap = SizedBox(height: AppSpacing.md);
    return PopScope(
      canPop: !_editing || !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmDiscard());
      },
      child: SafeArea(
        bottom: _editing,
        child: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(
            12,
            AppSpacing.sm,
            12,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(editing: _editing),
              gap,
              SegmentedTabs<LogTab>(
                options: [
                  (LogTab.workout, l.workoutTab),
                  (LogTab.running, l.running),
                ],
                icons: const [Icons.fitness_center, Icons.directions_run],
                dots: [_draft.hasStrengthInput, _draft.hasRunInput],
                dotLabel: l.logHasInput,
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
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      key: const Key('logDate'),
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      onTap: _pickDate,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          children: [
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(formatDate(context, date)),
                              ),
                            ),
                            const Icon(Icons.expand_more, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              gap,
              _LabeledRow(
                icon: Icons.edit_outlined,
                label: l.workoutName,
                // The field carries the label itself.
                excludeLabel: true,
                child: Semantics(
                  label: l.workoutName,
                  child: TextField(
                    key: const Key('logName'),
                    controller: _draft.name,
                    onChanged: (_) => _changed(),
                    decoration: formDecoration(
                      hint: _defaultName(l, read.exercises),
                    ),
                  ),
                ),
              ),
              gap,
              Row(
                children: [
                  const Icon(Icons.notes, size: 18, color: AppColors.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ExcludeSemantics(child: Text(l.notesOptional)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                label: l.notesOptional,
                child: TextField(
                  key: const Key('logNotes'),
                  controller: _draft.notes,
                  onChanged: (_) => _changed(),
                  minLines: 2,
                  maxLines: 4,
                  decoration: formDecoration(),
                ),
              ),
              gap,
              if (_tab == LogTab.workout)
                ..._workout(l, errors)
              else
                ..._running(l, _tried ? read : null),
              gap,
              if (nothing) ...[
                FormError(
                  _draft.untickedSets > 0
                      ? l.logNothingTicked
                      : _draft.untickedRun
                      ? l.logRunNotTicked
                      : l.logNothingToSave,
                ),
                gap,
              ],
              // Without sets, the error above already says it.
              if (_unticked(l) case final text?
                  when !nothing || _draft.untickedSets > 0) ...[
                Text(
                  l.localeName == 'ko' ? keepAll(text) : text,
                  key: const Key('logUnticked'),
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              NeonButton(
                icon: Icons.check,
                label: l.saveWorkout,
                onPressed: _saving ? null : _save,
              ),
              if (!_editing && _dirty) ...[
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  key: const Key('logClear'),
                  onPressed: _saving ? null : _clear,
                  child: Text(l.logClear),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _workout(AppLocalizations l, Map<Object, InputError> errors) {
    const gap = SizedBox(height: AppSpacing.md);
    final muscles = detectMuscles([
      for (final e in _draft.exercises)
        WorkoutExercise(id: e.id, exerciseId: e.exerciseId, sets: const []),
    ]);
    final volume = calculateWorkoutVolume(
      Workout(
        id: '',
        name: '',
        date: DateTime.utc(2000),
        createdAt: DateTime.utc(2000),
        exercises: _draft.read().exercises,
        bodyweightKg: widget.workout?.bodyweightKg,
      ),
      fallbackBodyweightKg: ref.watch(profileProvider).value?.weightKg ?? 0,
    );
    final history = _editing
        ? const <Workout>[]
        : ref.watch(workoutsProvider).value ?? const <Workout>[];
    return [
      Text(l.muscles),
      const SizedBox(height: AppSpacing.sm),
      if (muscles.isEmpty)
        Text(l.logNoMuscles, style: const TextStyle(color: AppColors.textMuted))
      else
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final m in muscles)
              StatusChip(label: muscleName(l, m), status: ChipStatus.neutral),
          ],
        ),
      gap,
      for (final (i, e) in _draft.exercises.indexed) ...[
        ExercisePanel(
          key: ObjectKey(e),
          draft: _draft,
          exercise: e,
          index: i,
          errors: errors,
          last: lastTime(history, e.exerciseId),
          thisYear: ref.watch(todayProvider).year,
          onChanged: _changed,
        ),
        gap,
      ],
      NeonOutlinedButton(
        icon: Icons.add,
        label: l.addExercise,
        onPressed: _addExercise,
      ),
      if (_draft.exercises.isNotEmpty) ...[
        gap,
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.md,
          children: [
            Text(l.totalVolume),
            Text(
              formatVolume(l, volume),
              key: const Key('logVolume'),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ],
    ];
  }

  List<Widget> _running(AppLocalizations l, DraftResult? read) {
    const gap = SizedBox(height: AppSpacing.md);
    final distanceUnit = l.units == Units.imperial ? 'mi' : 'km';
    final km = _draft.runKm;
    final seconds = _draft.runDuration;
    Widget number(
      String key,
      String label,
      TextEditingController c, {
      required bool error,
      String? suffix,
      bool decimal = false,
    }) => Semantics(
      label: label,
      child: TextField(
        key: Key(key),
        controller: c,
        onChanged: (_) {
          if (_draft.runDone != null) _draft.runDone = true;
          _changed();
        },
        textAlign: TextAlign.center,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        decoration: formDecoration(error: error, hint: '0', suffix: suffix),
      ),
    );
    Widget part(String key, String label, TextEditingController c) => Expanded(
      child: Column(
        children: [
          number(key, label, c, error: read?.runTime != null),
          const SizedBox(height: AppSpacing.xs),
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
        ],
      ),
    );
    final distanceError = read?.runDistance;
    final timeError = read?.runTime;
    return [
      if (_draft.runDone case final done?) ...[
        Material(
          type: MaterialType.transparency,
          child: CheckboxListTile(
            key: const Key('runDone'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: done,
            onChanged: (v) {
              _draft.runDone = v;
              _changed();
            },
            title: Text(l.logRunDone),
          ),
        ),
        gap,
      ],
      PanelCard(
        icon: Icons.route,
        // The field shows its unit only once something is typed.
        title: '${l.distance} ($distanceUnit)',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            number(
              'runDistance',
              l.distance,
              _draft.runDistance,
              error: distanceError != null,
              suffix: distanceUnit,
              decimal: true,
            ),
            if (distanceError != null)
              FormError(inputErrorText(l, distanceError)),
          ],
        ),
      ),
      gap,
      PanelCard(
        icon: Icons.timer_outlined,
        title: l.duration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                part('runH', l.logHours, _draft.runHours),
                const SizedBox(width: AppSpacing.sm),
                part('runM', l.logMinutes, _draft.runMinutes),
                const SizedBox(width: AppSpacing.sm),
                part('runS', l.logSecondsShort, _draft.runSeconds),
              ],
            ),
            if (timeError != null) FormError(inputErrorText(l, timeError)),
          ],
        ),
      ),
      gap,
      PanelCard(
        icon: Icons.directions_run,
        title: l.averagePace,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          children: [
            Text(
              km != null && seconds != null
                  ? formatPace(l, km, seconds)
                  : l.paceValue('–:––'),
              key: const Key('logPace'),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (km != null && seconds != null)
              Text(
                '${formatKm(l, km)} / ${formatDuration(seconds)}',
                style: const TextStyle(color: AppColors.textMuted),
              ),
          ],
        ),
      ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.editing});

  final bool editing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          // maybePop, so that unsaved edits are asked about.
          onPressed: () => context.canPop()
              ? Navigator.maybePop(context)
              : context.go('/dashboard'),
        ),
        Expanded(
          child: Text(
            editing ? l.logEditTitle : l.logWorkoutTitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        if (editing)
          const SizedBox(width: 48)
        else
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined),
            tooltip: l.calendar,
            onPressed: () => context.push('/history'),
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
    this.excludeLabel = false,
  });

  /// True when [child] already has the label in its semantics.
  final bool excludeLabel;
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
                child: ExcludeSemantics(
                  excluding: excludeLabel,
                  child: WholeWords(
                    Text(
                      Localizations.localeOf(context).languageCode == 'ko'
                          ? keepAll(label)
                          : label,
                      semanticsLabel: label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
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
