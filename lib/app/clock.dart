import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Overridden in tests to fix the current time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The device's local calendar date, in the date-only UTC form workouts use.
DateTime todayOf(DateTime Function() clock) {
  final now = clock().toLocal();
  return DateTime.utc(now.year, now.month, now.day);
}
