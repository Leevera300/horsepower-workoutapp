import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/exercise_name.dart';

import 'helpers.dart';

void main() {
  const specMuscles = {
    'bench_press': 'chest triceps shoulders',
    'squat': 'quads glutes hamstrings core',
    'deadlift': 'hamstrings glutes back core',
    'pull_up': 'back biceps',
    'shoulder_press': 'shoulders triceps',
    'bicep_curl': 'biceps',
    'triceps_pushdown': 'triceps',
    'leg_press': 'quads glutes',
    'running': 'cardio quads hamstrings calves',
  };
  for (final MapEntry(:key, :value) in specMuscles.entries) {
    test('$key muscles', () {
      expect(
        detectMuscles([ex(key, [])]).map((m) => m.name).toSet(),
        value.split(' ').toSet(),
      );
    });
  }

  test('detection merges exercises and ignores unknown ids', () {
    expect(
      detectMuscles([
        ex('bicep_curl', []),
        ex('nope', []),
        ex('calf_raise', []),
      ]),
      {MuscleGroup.biceps, MuscleGroup.calves},
    );
  });

  test('entries are consistent', () {
    final ids = exerciseCatalog.map((e) => e.id).toSet();
    expect(ids.length, exerciseCatalog.length);
    for (final e in exerciseCatalog) {
      expect(e.muscles, containsAll(e.secondaryMuscles), reason: e.id);
      expect(exerciseById(e.id), e);
    }
    expect(
      {
        for (final e in exerciseCatalog)
          if (e.lift != null) e.id: e.lift,
      },
      {
        'bench_press': StrengthLift.bench,
        'squat': StrengthLift.squat,
        'deadlift': StrengthLift.deadlift,
      },
    );
    expect(exerciseById('nope'), isNull);
  });

  test('every exercise has a name in both languages', () async {
    for (final locale in AppLocalizations.supportedLocales) {
      final l = await AppLocalizations.delegate.load(
        Locale(locale.languageCode),
      );
      for (final e in exerciseCatalog) {
        expect(exerciseName(l, e.id), isNot(e.id));
      }
      expect(exerciseName(l, 'nope'), 'nope');
    }
  });
}
