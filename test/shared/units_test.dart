import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/exercise_progress.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/features/stats/progress_metric_format.dart';
import 'package:horsepower/shared/profile_labels.dart';
import 'package:horsepower/shared/units.dart';
import 'package:horsepower/shared/workout_format.dart';

import '../domain/helpers.dart';

void main() {
  test('choices saved by older versions keep their meaning', () {
    expect(Units.parse(''), Units.metric);
    expect(Units.parse('metric'), Units.metric);
    expect(Units.parse('imperial'), Units.imperial);
  });

  final all = [
    for (final pounds in [false, true])
      for (final miles in [false, true])
        for (final inches in [false, true])
          Units(pounds: pounds, miles: miles, inches: inches),
  ];
  for (final units in all) {
    test('texts in ${units.saved}', () async {
      expect(Units.parse(units.saved), units);
      for (final language in ['en', 'ko']) {
        final l = await UnitsLocalizationsDelegate(units)
            .load(Locale(language));
        expect(l.localeName, language);
        expect(l.units, units);
        for (final s in [l.weightKg, l.profileWeightKg, l.kgValue(1)]) {
          expect(s, contains(units.pounds ? 'lb' : 'kg'));
        }
        for (final s in [
          l.distanceKm,
          l.rankingsKm('1'),
          l.paceValue('5:00'),
        ]) {
          expect(s, contains(units.miles ? 'mi' : 'km'));
        }
        expect(l.profileHeightCm, contains(units.inches ? 'in' : 'cm'));
      }
    });
  }

  test('weight classes hold what they say, in pounds too', () async {
    final l = await const UnitsLocalizationsDelegate(Units(pounds: true))
        .load(const Locale('en'));
    String of(double kg) => weightClassName(l, WeightClass.fromKg(kg));
    const lb = 0.45359237;
    expect(of(110 * lb), 'Under 110.2 lb');
    expect(of(110.1 * lb), 'Under 110.2 lb');
    expect(of(110.2 * lb), '110.2 – 132.3 lb');
    expect(of(50), '110.2 – 132.3 lb');
    expect(of(120), '264.6 lb+');
    expect(WeightClass.fromKg(49.9), WeightClass.under50);
  });

  test('pace per mile is rounded once', () async {
    final l = await const UnitsLocalizationsDelegate(Units(miles: true))
        .load(const Locale('en'));
    // 261.5 s/km: 420.84 s a mile, but 421.6 from a rounded 262.
    expect(formatMetric(l, ProgressMetric.pace, 261.5), '7:01 /mi');
  });

  test('cardio of all kinds counts in the totals', () {
    final w = workout('a', day(12, 1), [
      ex('running', [run(5, 1500)]),
      ex('cycling', [run(15, 1800)]),
      ex('plank', const [WorkoutSet(id: 'p', durationSeconds: 60)]),
    ]);
    expect(cardioTotals(w), (km: 20.0, seconds: 3300));
    expect(runTotals(w), (km: 5.0, seconds: 1500));
  });
}
