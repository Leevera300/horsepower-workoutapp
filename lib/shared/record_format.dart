import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/workout_format.dart';

String recordName(AppLocalizations l, RecordType t) => switch (t) {
  RecordType.benchPress => l.benchPress,
  RecordType.squat => l.squat,
  RecordType.deadlift => l.deadlift,
  RecordType.powerliftingTotal => l.powerliftingTotal,
  RecordType.fastestMile => l.fastestMile,
  RecordType.fastest5k => l.fastest5k,
  RecordType.longestRun => l.longestRun,
  RecordType.mostWeeklyDistance => l.weeklyDistance,
  RecordType.longestStreak => l.workoutStreak,
  RecordType.mostWeeklyVolume => l.weeklyVolume,
  RecordType.benchE1rm => l.recordBenchE1rm,
  RecordType.squatE1rm => l.recordSquatE1rm,
  RecordType.deadliftE1rm => l.recordDeadliftE1rm,
};

/// A record's value with its unit: kg, km, days, or a time from seconds.
String formatRecordValue(AppLocalizations l, RecordType type, double v) {
  switch (type) {
    case RecordType.benchPress ||
        RecordType.squat ||
        RecordType.deadlift ||
        RecordType.powerliftingTotal ||
        RecordType.benchE1rm ||
        RecordType.squatE1rm ||
        RecordType.deadliftE1rm ||
        RecordType.mostWeeklyVolume:
      return formatVolume(l, v);
    case RecordType.longestRun || RecordType.mostWeeklyDistance:
      return formatKm(l, v);
    case RecordType.longestStreak:
      return l.rankingsDays(v.round());
    case RecordType.fastestMile || RecordType.fastest5k:
      final s = v.round();
      String two(int n) => '$n'.padLeft(2, '0');
      return s < 3600
          ? '${s ~/ 60}:${two(s % 60)}'
          : '${s ~/ 3600}:${two(s ~/ 60 % 60)}:${two(s % 60)}';
  }
}
