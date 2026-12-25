import 'package:flutter/foundation.dart';
import 'package:horsepower/domain/records.dart' show mileKm;
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/l10n/app_localizations_en.dart';
import 'package:horsepower/l10n/app_localizations_ko.dart';
import 'package:material_ui/material_ui.dart';

const _lbKg = 0.45359237;
const _inchCm = 2.54;

/// What weights and distances are shown and typed in, each chosen on its own.
/// Storage and every calculation stay in kg, km and cm.
///
/// The names are saved on the phone, so they must not change.
enum Units {
  metric(pounds: false, miles: false),
  imperial(pounds: true, miles: true),
  kgMiles(pounds: false, miles: true),
  poundsKm(pounds: true, miles: false);

  Units({required this.pounds, required this.miles});

  factory Units.of({required bool pounds, required bool miles}) =>
      values.firstWhere((u) => u.pounds == pounds && u.miles == miles);

  final bool pounds;
  final bool miles;

  /// One unit of weight (kg or lb) in kg, of distance (km or mi) in km, and of
  /// height in cm. Height follows the weight: cm with kg, inches with lb.
  double get kg => pounds ? _lbKg : 1;
  double get km => miles ? mileKm : 1;
  double get cm => pounds ? _inchCm : 1;
}

String _lb(String s) => s.replaceAll('kg', 'lb');
String _mi(String s) => s.replaceAll('km', 'mi');
int _toLb(int kg) => (kg / _lbKg).round();

// The texts with pounds and miles. Weight classes and limits are converted
// here; other numbers come in converted, from the format functions in
// workout_format.dart, which look at [UnitsOf.units].

mixin _Pounds on AppLocalizations {
  @override
  String get weightKg => _lb(super.weightKg);
  @override
  String get profileWeightKg => _lb(super.profileWeightKg);
  @override
  String get profileHeightCm => super.profileHeightCm.replaceAll('cm', 'in');
  @override
  String kgValue(num value) => _lb(super.kgValue(value));
  @override
  String weightUnder(int kg) => _lb(super.weightUnder(_toLb(kg)));
  @override
  String weightRange(int low, int high) =>
      _lb(super.weightRange(_toLb(low), _toLb(high)));
  @override
  String weightFrom(int kg) => _lb(super.weightFrom(_toLb(kg)));
  @override
  String logErrorWeight(int max) => _lb(super.logErrorWeight(_toLb(max)));
}

mixin _Miles on AppLocalizations {
  @override
  String get distanceKm => _mi(super.distanceKm);
  @override
  String rankingsKm(String value) => _mi(super.rankingsKm(value));
  @override
  String paceValue(String pace) => _mi(super.paceValue(pace));
  @override
  String logErrorDistance(int max) =>
      _mi(super.logErrorDistance((max / mileKm).round()));
  @override
  String logErrorPace(String pace) => _mi(super.logErrorPace(pace));
}

class _PoundsEn = AppLocalizationsEn with _Pounds;
class _MilesEn = AppLocalizationsEn with _Miles;
class _PoundsMilesEn = AppLocalizationsEn with _Pounds, _Miles;
class _PoundsKo = AppLocalizationsKo with _Pounds;
class _MilesKo = AppLocalizationsKo with _Miles;
class _PoundsMilesKo = AppLocalizationsKo with _Pounds, _Miles;

extension UnitsOf on AppLocalizations {
  Units get units => Units.of(pounds: this is _Pounds, miles: this is _Miles);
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
    final ko = locale.languageCode == 'ko';
    return switch (units) {
      Units.metric => AppLocalizations.delegate.load(locale),
      Units.imperial => SynchronousFuture(
        ko ? _PoundsMilesKo() : _PoundsMilesEn(),
      ),
      Units.kgMiles => SynchronousFuture(ko ? _MilesKo() : _MilesEn()),
      Units.poundsKm => SynchronousFuture(ko ? _PoundsKo() : _PoundsEn()),
    };
  }

  @override
  bool shouldReload(UnitsLocalizationsDelegate old) => old.units != units;
}
