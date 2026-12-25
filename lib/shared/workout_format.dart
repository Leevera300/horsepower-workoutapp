import 'package:horsepower/domain/workout.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

String _two(int n) => '$n'.padLeft(2, '0');

/// M:SS, or H:MM:SS from one hour.
String formatDuration(int seconds) {
  final h = seconds ~/ 3600;
  final ms = _two(seconds % 60);
  return h > 0 ? '$h:${_two(seconds ~/ 60 % 60)}:$ms' : '${seconds ~/ 60}:$ms';
}

/// Seconds from "30" (minutes), "30:00" or "1:00:00"; null when invalid.
int? parseDuration(String text) {
  final parts = text.trim().split(':');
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
String inputNumber(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

/// "5 km", "6.2 km": the one way distances are shown. The workout detail
/// allows two [decimals].
String formatKm(AppLocalizations l, double km, {int decimals = 1}) =>
    l.rankingsKm(
      NumberFormat('#,##0.${'#' * decimals}', l.localeName).format(km),
    );

/// 2026-11-09 (Mon)
String formatDate(BuildContext context, DateTime date) => DateFormat(
  'yyyy-MM-dd (E)',
  Localizations.localeOf(context).toLanguageTag(),
).format(date);

/// Distance in km and time in seconds over all runs of [workout].
({double km, int seconds}) runTotals(Workout workout) {
  var km = 0.0;
  var seconds = 0;
  for (final e in workout.exercises) {
    if (e.exerciseId != 'running') continue;
    for (final s in e.sets) {
      km += s.distanceKm ?? 0;
      seconds += s.durationSeconds ?? 0;
    }
  }
  return (km: km, seconds: seconds);
}

/// "6:00 /km"
String formatPace(AppLocalizations l, double km, int seconds) =>
    l.paceValue(formatDuration((seconds / km).round()));
