import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/shared/units.dart';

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
}
