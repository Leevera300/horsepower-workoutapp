import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/body_weight_repository.dart';
import 'package:horsepower/data/workout_repository.dart';
import 'package:horsepower/domain/exercise_progress.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/features/onboarding/profile_form.dart';
import 'package:horsepower/features/stats/exercise_progress_screen.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/report_failure.dart';
import 'package:horsepower/shared/units.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';

/// Body weight over time, and where it is logged.
class BodyWeightPanel extends ConsumerWidget {
  const BodyWeightPanel({super.key});

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    ProgressPoint p,
  ) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(bodyWeightRepositoryProvider);
    try {
      await repository.delete(p.date);
      messenger.showSnackBar(
        SnackBar(
          content: Text(l.bodyWeightDeleted),
          // With an action it would otherwise stay until dismissed.
          persist: false,
          action: SnackBarAction(
            label: l.bodyWeightUndo,
            onPressed: () => repository.save(p.date, p.value),
          ),
        ),
      );
    } on Object catch (e, stack) {
      reportFailure(e, stack, messenger, l.actionFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final weights = ref.watch(bodyWeightsProvider).value ?? const [];
    // Saving a profile makes the first entry, so this is only while loading.
    if (weights.isEmpty) return const SizedBox();
    final workouts = (ref.watch(workoutsProvider).value ?? const <Workout>[])
        .where(
          (w) =>
              !w.date.isBefore(weights.first.date) &&
              !w.date.isAfter(weights.last.date),
        )
        .length;
    return ProgressPanel(
      // A new or deleted entry moves the picked point back to the latest.
      key: ValueKey(weights.length),
      metric: ProgressMetric.bodyWeight,
      points: [
        for (final w in weights)
          ProgressPoint(
            workoutId: '',
            date: w.date,
            value: w.kg,
            isBest: false,
          ),
      ],
      footer: (picked) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (weights.length > 1 && workouts > 0)
            Text(
              l.bodyWeightWorkouts(workouts),
              key: const Key('bodyWeightWorkouts'),
              style: const TextStyle(color: AppColors.textMuted),
            ),
          const SizedBox(height: AppSpacing.md),
          NeonButton(
            key: const Key('bodyWeightLog'),
            icon: Icons.add,
            label: l.bodyWeightLog,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => _LogDialog(weights),
            ),
          ),
          // The profile needs one weight, so the last entry stays.
          if (weights.length > 1)
            TextButton(
              key: const Key('bodyWeightDelete'),
              onPressed: () => _delete(context, ref, picked),
              child: Text(l.bodyWeightDelete),
            ),
        ],
      ),
    );
  }
}

class _LogDialog extends ConsumerStatefulWidget {
  const _LogDialog(this.weights);

  /// Oldest first, never empty.
  final List<BodyWeight> weights;

  @override
  ConsumerState<_LogDialog> createState() => _LogDialogState();
}

class _LogDialogState extends ConsumerState<_LogDialog> {
  late final double _unit = AppLocalizations.of(context).units.kg;

  /// What the box starts from: the weight of [_date], or else the latest.
  late double _shownKg = widget.weights.last.kg;
  String get _old => shownMeasure(_shownKg, _unit);
  late final _weight = TextEditingController(text: _old)..selection = _all;
  TextSelection get _all =>
      TextSelection(baseOffset: 0, extentOffset: _old.length);
  late DateTime _date = todayOf(ref.read(clockProvider));
  String? _error;

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  /// Typing replaces the old weight instead of adding to it.
  void _selectOld() {
    if (_weight.text == _old) _weight.selection = _all;
  }

  Future<void> _pickDate() async {
    final today = todayOf(ref.read(clockProvider));
    // The picker works in local dates; entries in date-only UTC.
    DateTime local(DateTime d) => DateTime(d.year, d.month, d.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: local(_date),
      firstDate: DateTime(2000),
      lastDate: local(today),
      currentDate: local(today),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateTime.utc(picked.year, picked.month, picked.day);
      // What was typed stays.
      if (_weight.text != _old) return;
      _shownKg = [
        ...widget.weights.where((w) => w.date == _date),
        widget.weights.last,
      ].first.kg;
      _weight.text = _old;
      _selectOld();
    });
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final kg = readMeasure(_weight, _unit, _shownKg, 30, 300);
    if (kg == null) {
      setState(() => _error = measureRangeError(l, 30, 300, _unit));
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(bodyWeightRepositoryProvider).save(_date, kg);
      if (mounted) Navigator.pop(context);
    } on Object catch (e, stack) {
      reportFailure(e, stack, messenger, l.actionFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    return AlertDialog(
      backgroundColor: AppColors.panel,
      scrollable: true,
      title: Text(l.bodyWeightLog),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('bodyWeightField'),
            controller: _weight,
            autofocus: true,
            onTap: _selectOld,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l.profileWeightKg,
              errorText: _error,
              errorMaxLines: 3,
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const Key('bodyWeightDate'),
            icon: const Icon(Icons.calendar_month),
            label: Text(formatDate(context, _date)),
            onPressed: _pickDate,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            ko ? keepAll(l.bodyWeightLogHint) : l.bodyWeightLogHint,
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          key: const Key('bodyWeightSave'),
          onPressed: _save,
          child: Text(MaterialLocalizations.of(context).saveButtonLabel),
        ),
      ],
    );
  }
}
