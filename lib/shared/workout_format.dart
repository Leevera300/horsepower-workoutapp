import 'package:horsepower/domain/catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/units.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

String _two(int n) => '$n'.padLeft(2, '0');

/// "Dec 24", or "Dec 24, 2025" outside [thisYear].
String formatShortDay(
  BuildContext context,
  DateTime date, {
  required int thisYear,
}) {
  final m = MaterialLocalizations.of(context);
  return date.year == thisYear
      ? m.formatShortMonthDay(date)
      : m.formatShortDate(date);
}

/// M:SS, or H:MM:SS from one hour.
String formatDuration(int seconds) {
  final h = seconds ~/ 3600;
  final ms = _two(seconds % 60);
  return h > 0 ? '$h:${_two(seconds ~/ 60 % 60)}:$ms' : '${seconds ~/ 60}:$ms';
}

/// Seconds from "30" (minutes), "30:00", "1:00:00", or four to six digits
/// typed without the colons ("2530" is 25:30); null when invalid.
int? parseDuration(String text) {
  final digits = RegExp(r'^(\d{0,2}?)(\d\d)(\d\d)$').firstMatch(text.trim());
  final parts = digits == null
      ? text.trim().split(':')
      : [
          for (final g in digits.groups([1, 2, 3]))
            if (g!.isNotEmpty) g,
        ];
  if (parts.length > 3) return null;
  final n = [for (final p in parts) int.tryParse(p)];
  if (n.any((v) => v == null || v < 0)) return null;
  if (n.skip(1).any((v) => v! > 59)) return null;
  return switch (n) {
    [final m] => m! * 60,
    [final m, final s] => m! * 60 + s!,
    _ => n[0]! * 3600 + n[1]! * 60 + n[2]!,
  };
}

/// Decimals with "." or ",".
double? parseDecimal(String text) {
  final v = double.tryParse(text.trim().replaceAll(',', '.'));
  return v == null || !v.isFinite || v < 0 ? null : v;
}

/// "80", "82.5": what goes back into an input field.
String inputNumber(double v) => _plainNumber((v * 100).round() / 100);

String _plainNumber(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

/// "5 km", "6.25 km": the one way distances are shown.
String formatKm(AppLocalizations l, double km) => l.rankingsKm(
  NumberFormat('#,##0.##', l.localeName).format(km / l.units.km),
);

/// "80 kg", "82.5 kg" or "176.4 lb": the one way weights are shown.
String formatKg(AppLocalizations l, double kg) => l.kgValue(
  // Two decimals are enough for a plate, and hide what is left of converting.
  (kg / l.units.kg * 100).round() / 100,
);

/// Sums of many sets, to one decimal.
String formatVolume(AppLocalizations l, double kg) =>
    l.kgValue((kg / l.units.kg * 10).round() / 10);

/// "80 kg × 10", "Bodyweight × 15", "0:45" or "5 km  25:00".
String formatSet(AppLocalizations l, String exerciseId, WorkoutSet s) {
  final weight = s.weightKg ?? 0;
  final ownWeight =
      weight == 0 && exerciseById(exerciseId)?.bodyweightShare != null;
  return [
    if (ownWeight && s.reps != null)
      l.logBodyweight
    else if (s.weightKg != null)
      formatKg(l, weight),
    if (s.reps != null) '× ${s.reps}',
    if (s.distanceKm != null) formatKm(l, s.distanceKm!),
    if (s.durationSeconds != null) formatDuration(s.durationSeconds!),
  ].join(' ');
}

/// 2026-11-09 (Mon)
String formatDate(BuildContext context, DateTime date) => DateFormat(
  'yyyy-MM-dd (E)',
  Localizations.localeOf(context).toLanguageTag(),
).format(date);

/// Distance in km and time in seconds over all runs of [workout].
({double km, int seconds}) runTotals(Workout workout) =>
    _totals(workout, (id) => id == 'running');

/// Distance in km and time in seconds of all cardio in [workout].
({double km, int seconds}) cardioTotals(Workout workout) => _totals(
  workout,
  (id) => exerciseById(id)?.tracking == ExerciseTracking.distanceTime,
);

({double km, int seconds}) _totals(
  Workout workout,
  bool Function(String exerciseId) counts,
) {
  var km = 0.0;
  var seconds = 0;
  for (final e in workout.exercises) {
    if (!counts(e.exerciseId)) continue;
    for (final s in e.sets) {
      km += s.distanceKm ?? 0;
      seconds += s.durationSeconds ?? 0;
    }
  }
  return (km: km, seconds: seconds);
}

/// "6:00 /km"
String formatPace(AppLocalizations l, double km, num seconds) =>
    l.paceValue(formatDuration((seconds / km * l.units.km).round()));
