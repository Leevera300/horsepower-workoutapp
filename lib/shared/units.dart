import 'package:flutter/foundation.dart';
import 'package:horsepower/domain/records.dart' show mileKm;
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/l10n/app_localizations_en.dart';
import 'package:horsepower/l10n/app_localizations_ko.dart';
import 'package:material_ui/material_ui.dart';

const _lbKg = 0.45359237;
const _inchCm = 2.54;

/// What weights and distances are shown and typed in. Storage and every
/// calculation stay in kg, km and cm.
enum Units {
  metric(kg: 1, km: 1, cm: 1),
  imperial(kg: _lbKg, km: mileKm, cm: _inchCm);

  Units({required this.kg, required this.km, required this.cm});

  /// One unit of weight (kg or lb) in kg, of distance (km or mi) in km, and of
  /// height (cm or in) in cm.
  final double kg;
  final double km;
  final double cm;
}

String _lb(String s) => s.replaceAll('kg', 'lb');
String _mi(String s) => s.replaceAll('km', 'mi');
int _toLb(int kg) => (kg / _lbKg).round();

// The texts with pounds and miles. Weight classes and limits are converted
// here; other numbers come in converted, from the format functions in
// workout_format.dart, which look at [UnitsOf.units].

class _ImperialEn extends AppLocalizationsEn {
  @override
  String get weightKg => _lb(super.weightKg);
  @override
  String get distanceKm => _mi(super.distanceKm);
  @override
  String get profileWeightKg => _lb(super.profileWeightKg);
  @override
  String get profileHeightCm => super.profileHeightCm.replaceAll('cm', 'in');
  @override
  String kgValue(num value) => _lb(super.kgValue(value));
  @override
  String rankingsKm(String value) => _mi(super.rankingsKm(value));
  @override
  String paceValue(String pace) => _mi(super.paceValue(pace));
  @override
  String weightUnder(int kg) => _lb(super.weightUnder(_toLb(kg)));
  @override
  String weightRange(int low, int high) =>
      _lb(super.weightRange(_toLb(low), _toLb(high)));
  @override
  String weightFrom(int kg) => _lb(super.weightFrom(_toLb(kg)));
  @override
  String logErrorWeight(int max) => _lb(super.logErrorWeight(_toLb(max)));
  @override
  String logErrorDistance(int max) =>
      _mi(super.logErrorDistance((max / mileKm).round()));
  @override
  String logErrorPace(String pace) => _mi(super.logErrorPace(pace));
}

class _ImperialKo extends AppLocalizationsKo {
  @override
  String get weightKg => _lb(super.weightKg);
  @override
  String get distanceKm => _mi(super.distanceKm);
  @override
  String get profileWeightKg => _lb(super.profileWeightKg);
  @override
  String get profileHeightCm => super.profileHeightCm.replaceAll('cm', 'in');
  @override
  String kgValue(num value) => _lb(super.kgValue(value));
  @override
  String rankingsKm(String value) => _mi(super.rankingsKm(value));
  @override
  String paceValue(String pace) => _mi(super.paceValue(pace));
  @override
  String weightUnder(int kg) => _lb(super.weightUnder(_toLb(kg)));
  @override
  String weightRange(int low, int high) =>
      _lb(super.weightRange(_toLb(low), _toLb(high)));
  @override
  String weightFrom(int kg) => _lb(super.weightFrom(_toLb(kg)));
  @override
  String logErrorWeight(int max) => _lb(super.logErrorWeight(_toLb(max)));
  @override
  String logErrorDistance(int max) =>
      _mi(super.logErrorDistance((max / mileKm).round()));
  @override
  String logErrorPace(String pace) => _mi(super.logErrorPace(pace));
}

extension UnitsOf on AppLocalizations {
  Units get units => this is _ImperialEn || this is _ImperialKo
      ? Units.imperial
      : Units.metric;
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
  Future<AppLocalizations> load(Locale locale) {
    if (units == Units.metric) return AppLocalizations.delegate.load(locale);
    return SynchronousFuture(
      locale.languageCode == 'ko' ? _ImperialKo() : _ImperialEn(),
    );
  }

  @override
  bool shouldReload(UnitsLocalizationsDelegate old) => old.units != units;
}
