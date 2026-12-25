import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/log/form_fields.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/exercise_name.dart';
import 'package:horsepower/shared/muscle_name.dart';
import 'package:material_ui/material_ui.dart';

/// Returns the picked exercise id. Running has its own tab.
Future<String?> pickExercise(BuildContext context) =>
    showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColors.panel,
      builder: (_) => const _ExerciseSheet(),
    );

class _ExerciseSheet extends StatefulWidget {
  const _ExerciseSheet();

  @override
  State<_ExerciseSheet> createState() => _ExerciseSheetState();
}

class _ExerciseSheetState extends State<_ExerciseSheet> {
  String _query = '';

  static String _plain(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[\s\-]'), '');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final query = _plain(_query);
    final rows = <Widget>[];
    for (final category in ExerciseCategory.values) {
      final matches = [
        for (final e in exerciseCatalog)
          if (e.category == category &&
              e.id != 'running' &&
              _plain(exerciseName(l, e.id)).contains(query))
            e,
      ];
      if (matches.isEmpty) continue;
      rows.addAll([
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Semantics(
            header: true,
            child: Text(
              switch (category) {
                ExerciseCategory.push => l.logCategoryPush,
                ExerciseCategory.pull => l.logCategoryPull,
                ExerciseCategory.legs => l.logCategoryLegs,
                ExerciseCategory.core => l.core,
                ExerciseCategory.cardio => l.muscleCardio,
              },
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        for (final e in matches)
          ListTile(
            key: Key('pick_${e.id}'),
            title: Text(exerciseName(l, e.id)),
            subtitle: Text(
              e.muscles.map((m) => muscleName(l, m)).join(' · '),
              style: const TextStyle(color: AppColors.textMuted),
            ),
            onTap: () => Navigator.pop(context, e.id),
          ),
      ]);
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.85,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: TextField(
                key: const Key('exerciseSearch'),
                onChanged: (v) => setState(() => _query = v),
                decoration: formDecoration(hint: l.logSearch),
              ),
            ),
            Expanded(
              child: rows.isEmpty
                  ? Center(child: Text(l.logNoMatches))
                  : ListView(children: rows),
            ),
          ],
        ),
      ),
    );
  }
}
