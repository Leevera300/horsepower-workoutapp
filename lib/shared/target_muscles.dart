import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/muscle_name.dart';
import 'package:horsepower/shared/whole_words.dart';
import 'package:material_ui/material_ui.dart';

/// "Target: Chest · Also: Triceps, Shoulders".
class TargetMuscles extends StatelessWidget {
  const TargetMuscles(this.exerciseId, {super.key});

  final String exerciseId;

  @override
  Widget build(BuildContext context) {
    final exercise = exerciseById(exerciseId);
    if (exercise == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    String names(Iterable<MuscleGroup> muscles) =>
        muscles.map((m) => muscleName(l, m)).join(', ');
    final also = exercise.secondaryMuscles;
    final text = [
      l.targetMuscles(names(exercise.muscles.where((m) => !also.contains(m)))),
      if (also.isNotEmpty) l.alsoMuscles(names(also)),
    ].join(' · ');
    return Text(
      l.localeName == 'ko' ? keepAll(text) : text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: AppColors.textMuted),
    );
  }
}
