import 'package:flutter/foundation.dart';
import 'package:horsepower/domain/records.dart' show mileKm;
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/l10n/app_localizations_en.dart';
import 'package:horsepower/l10n/app_localizations_ko.dart';
import 'package:material_ui/material_ui.dart';

const _lbKg = 0.45359237;
const _inchCm = 2.54;

/// What weights, distances and heights are shown and typed in, each chosen on
/// its own. Storage and every calculation stay in kg, km and cm.
@immutable
class Units {
  const Units({this.pounds = false, this.miles = false, this.inches = false});

  /// Reads [saved]. Older versions saved 'metric' or 'imperial'.
  factory Units.parse(String saved) {
    if (saved == 'imperial') return imperial;
    final names = saved.split(' ');
    return Units(
      pounds: names.contains('lb'),
      miles: names.contains('mi'),
      inches: names.contains('in'),
    );
  }

  static const metric = Units();
  static const imperial = Units(pounds: true, miles: true, inches: true);

  final bool pounds;
  final bool miles;
  final bool inches;

  /// As kept on the phone, such as 'lb km cm'.
  String get saved =>
      '${pounds ? 'lb' : 'kg'} ${miles ? 'mi' : 'km'} ${inches ? 'in' : 'cm'}';

  /// One unit of weight (kg or lb) in kg, of distance (km or mi) in km, and of
  /// height (cm or in) in cm.
  double get kg => pounds ? _lbKg : 1;
  double get km => miles ? mileKm : 1;
  double get cm => inches ? _inchCm : 1;

  @override
  bool operator ==(Object other) => other is Units && other.saved == saved;
  @override
  int get hashCode => saved.hashCode;
}

// The texts in the chosen units. Weight classes and limits are converted here;
// other numbers come in converted, from the format functions in
// workout_format.dart, which look at [UnitsOf.units].

mixin _InUnits on AppLocalizations {
  Units get units;

  String _weight(String s) => units.pounds ? s.replaceAll('kg', 'lb') : s;
  String _distance(String s) => units.miles ? s.replaceAll('km', 'mi') : s;

  /// To one decimal, as body weights are shown: in whole pounds, 110 lb would
  /// be "under 110 lb".
  num _fromKg(num kg) => units.pounds ? (kg / units.kg * 10).round() / 10 : kg;

  @override
  String get weightKg => _weight(super.weightKg);
  @override
  String get profileWeightKg => _weight(super.profileWeightKg);
  @override
  String kgValue(num value) => _weight(super.kgValue(value));
  @override
  String weightUnder(num kg) => _weight(super.weightUnder(_fromKg(kg)));
  @override
  String weightRange(num low, num high) =>
      _weight(super.weightRange(_fromKg(low), _fromKg(high)));
  @override
  String weightFrom(num kg) => _weight(super.weightFrom(_fromKg(kg)));
  @override
  String logErrorWeight(int max) =>
      _weight(super.logErrorWeight((max / units.kg).floor()));

  @override
  String get distanceKm => _distance(super.distanceKm);
  @override
  String rankingsKm(String value) => _distance(super.rankingsKm(value));
  @override
  String paceValue(String pace) => _distance(super.paceValue(pace));
  @override
  String logErrorDistance(int max) =>
      _distance(super.logErrorDistance((max / units.km).floor()));
  @override
  String logErrorPace(String pace) => _distance(super.logErrorPace(pace));

  @override
  String get profileHeightCm => units.inches
      ? super.profileHeightCm.replaceAll('cm', 'in')
      : super.profileHeightCm;
}

class _En extends AppLocalizationsEn with _InUnits {
  _En(this.units);
  @override
  final Units units;
}

class _Ko extends AppLocalizationsKo with _InUnits {
  _Ko(this.units);
  @override
  final Units units;
}

extension UnitsOf on AppLocalizations {
  Units get units => switch (this) {
    _InUnits(:final units) => units,
    _ => Units.metric,
  };
}

/// Loads the texts in the chosen [units]; replaces AppLocalizations.delegate.
class UnitsLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const UnitsLocalizationsDelegate(this.units);

  final Units units;

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.delegate.isSupported(locale);

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(locale.languageCode == 'ko' ? _Ko(units) : _En(units));

  @override
  bool shouldReload(UnitsLocalizationsDelegate old) => old.units != units;
}
