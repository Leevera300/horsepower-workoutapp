import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';

String genderName(AppLocalizations l, Gender g) => switch (g) {
  Gender.male => l.genderMale,
  Gender.female => l.genderFemale,
  Gender.other => l.genderOther,
};

/// Bounds follow [WeightClass.fromKg]: 10 kg steps from 50 to 120.
String weightClassName(AppLocalizations l, WeightClass w) => switch (w) {
  WeightClass.under50 => l.weightUnder(50),
  WeightClass.from120 => l.weightFrom(120),
  _ => l.weightRange(40 + 10 * w.index, 50 + 10 * w.index),
};

String ageGroupName(AppLocalizations l, AgeGroup a) => switch (a) {
  AgeGroup.under18 => l.ageUnder(18),
  AgeGroup.from18to24 => l.ageRange(18, 24),
  AgeGroup.from25to29 => l.ageRange(25, 29),
  AgeGroup.from30to34 => l.ageRange(30, 34),
  AgeGroup.from35to39 => l.ageRange(35, 39),
  AgeGroup.from40to44 => l.ageRange(40, 44),
  AgeGroup.from45to49 => l.ageRange(45, 49),
  AgeGroup.from50to59 => l.ageRange(50, 59),
  AgeGroup.from60 => l.ageFrom(60),
};
