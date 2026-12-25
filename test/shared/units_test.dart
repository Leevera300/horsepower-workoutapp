import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/shared/units.dart';

void main() {
  test('saved choices keep their meaning', () {
    expect(
      Units.values.byName('metric'),
      Units.of(pounds: false, miles: false),
    );
    expect(
      Units.values.byName('imperial'),
      Units.of(pounds: true, miles: true),
    );
  });

  for (final language in ['en', 'ko']) {
    for (final units in Units.values) {
      test('$language texts in ${units.name}', () async {
        final l = await UnitsLocalizationsDelegate(units)
            .load(Locale(language));
        expect(l.localeName, language);
        expect(l.units, units);
        for (final s in [l.weightKg, l.profileWeightKg, l.kgValue(1)]) {
          expect(s, contains(units.pounds ? 'lb' : 'kg'));
        }
        expect(l.profileHeightCm, contains(units.pounds ? 'in' : 'cm'));
        for (final s in [
          l.distanceKm,
          l.rankingsKm('1'),
          l.paceValue('5:00'),
        ]) {
          expect(s, contains(units.miles ? 'mi' : 'km'));
        }
      });
    }
  }
}
