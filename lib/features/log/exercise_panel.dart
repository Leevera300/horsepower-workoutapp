import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/log/form_fields.dart';
import 'package:horsepower/features/log/log_draft.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/exercise_name.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/target_muscles.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:material_ui/material_ui.dart';

const _numberWidth = 26.0;
const _buttonWidth = 44.0;

/// One exercise and its sets.
class ExercisePanel extends StatelessWidget {
  const ExercisePanel({
    required this.draft,
    required this.exercise,
    required this.index,
    required this.errors,
    required this.onChanged,
    required this.thisYear,
    this.last,
    super.key,
  });

  /// What was done the last time.
  final ({DateTime date, List<WorkoutSet> sets})? last;

  final int thisYear;

  final WorkoutDraft draft;
  final ExerciseDraft exercise;
  final int index;
  final Map<Object, InputError> errors;

  /// Called after [draft] changed.
  final VoidCallback onChanged;

  void _move(int by) {
    draft.exercises
      ..removeAt(index)
      ..insert(index + by, exercise);
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const muted = TextStyle(color: AppColors.textMuted);
    final tracking = exercise.tracking;
    Widget head(String s) => Expanded(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(s, maxLines: 1, style: muted),
      ),
    );
    final error = errors[exercise];
    return PanelCard(
      icon: tracking == ExerciseTracking.distanceTime
          ? Icons.directions_bike
          : Icons.fitness_center,
      title: exerciseName(l, exercise.exerciseId),
      trailing: PopupMenuButton<VoidCallback>(
        key: Key('exerciseMenu_$index'),
        icon: const Icon(Icons.more_horiz),
        tooltip: l.exerciseMenu,
        color: AppColors.panelRaised,
        onSelected: (action) => action(),
        itemBuilder: (_) => [
          if (index > 0)
            PopupMenuItem(value: () => _move(-1), child: Text(l.logMoveUp)),
          if (index < draft.exercises.length - 1)
            PopupMenuItem(value: () => _move(1), child: Text(l.logMoveDown)),
          PopupMenuItem(
            value: () {
              draft.removeExercise(exercise);
              onChanged();
            },
            child: Text(l.logRemoveExercise),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TargetMuscles(exercise.exerciseId),
          const SizedBox(height: AppSpacing.xs),
          if (last case (:final date, :final sets)) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.logLastTime(
                      formatShortDay(context, date, thisYear: thisYear),
                      sets
                          .map((s) => formatSet(l, exercise.exerciseId, s))
                          .join(', '),
                    ),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textMuted),
                  ),
                ),
                TextButton(
                  key: Key('useLast_$index'),
                  onPressed: () async {
                    // Planned sets are unticked until they are done.
                    if (exercise.sets.any((s) => s.done && !s.isEmpty) &&
                        !await confirmChange(
                          context,
                          l.logUseLastTitle,
                          l.logUseLastBody,
                          l.logReplace,
                        )) {
                      return;
                    }
                    if (!context.mounted) return;
                    draft.fill(exercise, sets);
                    onChanged();
                  },
                  child: Text(l.logUseLast),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          Row(
            children: [
              SizedBox(
                width: _numberWidth,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(l.setColumn, maxLines: 1, style: muted),
                ),
              ),
              if (tracking == ExerciseTracking.weightReps) ...[
                head(l.weightKg),
                head(l.reps),
              ] else if (tracking == ExerciseTracking.bodyweight) ...[
                head(isTimedHold(exercise.exerciseId) ? l.logSeconds : l.reps),
              ] else ...[
                head(l.distanceKm),
                head(l.logTime),
              ],
              const SizedBox(width: _buttonWidth * 2),
            ],
          ),
          for (final (i, set) in exercise.sets.indexed)
            _SetRow(
              key: ObjectKey(set),
              tracking: tracking,
              timed: isTimedHold(exercise.exerciseId),
              bodyweight:
                  exerciseById(exercise.exerciseId)?.bodyweightShare != null,
              set: set,
              exerciseIndex: index,
              setIndex: i,
              error: errors[set],
              onChanged: onChanged,
              onRemove: () {
                draft.removeSet(exercise, set);
                onChanged();
              },
            ),
          if (error != null) FormError(inputErrorText(l, error)),
          const SizedBox(height: AppSpacing.sm),
          NeonOutlinedButton(
            icon: Icons.add,
            label: l.addSet,
            onPressed: () {
              exercise.sets.add(
                exercise.sets.isEmpty
                    ? SetDraft()
                    : SetDraft.copy(exercise.sets.last),
              );
              onChanged();
            },
          ),
        ],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({
    required this.tracking,
    required this.timed,
    required this.bodyweight,
    required this.set,
    required this.exerciseIndex,
    required this.setIndex,
    required this.error,
    required this.onChanged,
    required this.onRemove,
    super.key,
  });

  final ExerciseTracking tracking;

  /// Seconds instead of reps.
  final bool timed;

  /// The weight may stay empty.
  final bool bodyweight;
  final SetDraft set;
  final int exerciseIndex;
  final int setIndex;
  final InputError? error;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget field(
      String name,
      String label,
      TextEditingController c,
      bool bad, {
      TextInputType keyboard = const TextInputType.numberWithOptions(
        decimal: true,
      ),
      String? hint,
      ValueChanged<bool>? onFocus,
    }) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Semantics(
          label: '$label ${setIndex + 1}',
          child: _SetField(
            fieldKey: Key('${name}_${exerciseIndex}_$setIndex'),
            controller: c,
            keyboard: keyboard,
            onFocus: onFocus,
            onChanged: () {
              // Whoever writes down what they did has done it.
              set.done = true;
              onChanged();
            },
            muted: !set.done,
            error: bad,
            hint: hint,
          ),
        ),
      ),
    );
    final e = error;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: _numberWidth,
                child: Text('${setIndex + 1}', textAlign: TextAlign.center),
              ),
              if (tracking == ExerciseTracking.weightReps) ...[
                field(
                  'weight',
                  l.weightKg,
                  set.weight,
                  e == InputError.weight,
                  hint: bodyweight ? l.logBodyweightHint : null,
                ),
                field(
                  'reps',
                  l.reps,
                  set.reps,
                  e == InputError.reps,
                  keyboard: TextInputType.number,
                ),
              ] else if (tracking == ExerciseTracking.bodyweight)
                field(
                  'reps',
                  timed ? l.logSeconds : l.reps,
                  set.reps,
                  e != null,
                  keyboard: TextInputType.number,
                )
              else ...[
                field(
                  'distance',
                  l.distanceKm,
                  set.distance,
                  e == InputError.distance,
                ),
                field(
                  'time',
                  l.logTime,
                  set.time,
                  e == InputError.time,
                  keyboard: TextInputType.datetime,
                  hint: l.logTimeHint,
                  onFocus: (focused) {
                    // Shows how it was read: "2530" becomes 25:30.
                    final seconds = parseDuration(set.time.text);
                    if (focused || seconds == null) return;
                    set.time.text = formatDuration(seconds);
                    onChanged();
                  },
                ),
              ],
              MergeSemantics(
                child: Semantics(
                  label: '${l.setColumn} ${setIndex + 1}',
                  checked: set.done,
                  child: IconButton(
                    key: Key('done_${exerciseIndex}_$setIndex'),
                    tooltip: l.setDone,
                    constraints: const BoxConstraints.tightFor(
                      width: _buttonWidth,
                      height: _buttonWidth,
                    ),
                    icon: Icon(
                      set.done ? Icons.check_circle : Icons.circle_outlined,
                      color: set.done ? AppColors.primary : AppColors.textMuted,
                      size: 22,
                    ),
                    onPressed: () {
                      set.done = !set.done;
                      onChanged();
                    },
                  ),
                ),
              ),
              IconButton(
                key: Key('removeSet_${exerciseIndex}_$setIndex'),
                tooltip: l.logRemoveSet,
                constraints: const BoxConstraints.tightFor(
                  width: _buttonWidth,
                  height: _buttonWidth,
                ),
                icon: const Icon(
                  Icons.close,
                  color: AppColors.textMuted,
                  size: 18,
                ),
                onPressed: onRemove,
              ),
            ],
          ),
          if (e != null) FormError(inputErrorText(l, e)),
        ],
      ),
    );
  }
}

/// Looks empty when tapped, so that typing starts a new number. [controller]
/// keeps the old one until something is typed.
class _SetField extends StatefulWidget {
  const _SetField({
    required this.fieldKey,
    required this.controller,
    required this.keyboard,
    required this.onChanged,
    required this.muted,
    required this.error,
    this.onFocus,
    this.hint,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final TextInputType keyboard;
  final VoidCallback onChanged;
  final bool muted;
  final bool error;
  final ValueChanged<bool>? onFocus;
  final String? hint;

  @override
  State<_SetField> createState() => _SetFieldState();
}

class _SetFieldState extends State<_SetField> {
  final _typed = TextEditingController();
  bool _focused = false;

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: (focused) {
      setState(() {
        _focused = focused;
        _typed.clear();
      });
      widget.onFocus?.call(focused);
    },
    child: TextField(
      key: widget.fieldKey,
      controller: _focused ? _typed : widget.controller,
      textAlign: TextAlign.center,
      keyboardType: widget.keyboard,
      onChanged: (text) {
        widget.controller.text = text;
        widget.onChanged();
      },
      // Otherwise the box stays empty while another control is used.
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      style: widget.muted ? const TextStyle(color: AppColors.textMuted) : null,
      decoration: formDecoration(
        error: widget.error,
        // Not over an old number that is still there.
        hint: widget.controller.text.isEmpty ? widget.hint : null,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      ),
    ),
  );
}
