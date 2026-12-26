import 'package:horsepower/domain/exercise_progress.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/units.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:intl/intl.dart';

String metricName(AppLocalizations l, ProgressMetric m) => switch (m) {
  ProgressMetric.heaviest => l.metricHeaviest,
  ProgressMetric.volume => l.metricVolume,
  ProgressMetric.mostReps => l.metricMostReps,
  ProgressMetric.totalReps => l.metricTotalReps,
  ProgressMetric.distance => l.metricDistance,
  ProgressMetric.pace => l.metricPace,
  ProgressMetric.time => l.metricTime,
  ProgressMetric.bodyWeight => l.bodyWeight,
};

/// [value] as [exerciseProgress] gives it, with its unit.
String formatMetric(AppLocalizations l, ProgressMetric m, double value) =>
    switch (m) {
      ProgressMetric.heaviest => formatKg(l, value),
      // One decimal, as scales have.
      ProgressMetric.volume ||
      ProgressMetric.bodyWeight => formatVolume(l, value),
      ProgressMetric.mostReps ||
      ProgressMetric.totalReps => l.progressRepsValue(value.round()),
      ProgressMetric.distance => formatKm(l, value),
      ProgressMetric.pace => formatPace(l, 1, value.round()),
      ProgressMetric.time => formatDuration(value.round()),
    };

/// How far [last] is from [first], in words.
String formatChange(
  AppLocalizations l,
  ProgressMetric m,
  double first,
  double last,
) {
  final change = formatMetric(l, m, (last - first).abs());
  final same = change == formatMetric(l, m, 0);
  if (m == ProgressMetric.bodyWeight) {
    if (same) return l.bodyWeightSame;
    return last > first ? l.bodyWeightUp(change) : l.bodyWeightDown(change);
  }
  if (same) return l.progressSame;
  return switch ((m == ProgressMetric.pace, last > first)) {
    (true, true) => l.progressSlower(change),
    (true, false) => l.progressFaster(change),
    (false, true) => l.progressUp(change),
    (false, false) => l.progressDown(change),
  };
}

/// [value] in the units it is shown in, for the axis.
double toAxis(AppLocalizations l, ProgressMetric m, double value) =>
    switch (m) {
      ProgressMetric.heaviest ||
      ProgressMetric.volume ||
      ProgressMetric.bodyWeight => value / l.units.kg,
      ProgressMetric.distance => value / l.units.km,
      ProgressMetric.pace => value * l.units.km,
      _ => value,
    };

/// A label on the axis, without its unit.
String formatAxis(AppLocalizations l, ProgressMetric m, double axisValue) =>
    switch (m) {
      ProgressMetric.pace ||
      ProgressMetric.time => formatDuration(axisValue.round()),
      _ => NumberFormat('#,##0.##', l.localeName).format(axisValue),
    };
