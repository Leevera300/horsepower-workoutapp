import 'package:horsepower/domain/date_only.dart';
import 'package:horsepower/domain/workout.dart';

// Every date here is date-only UTC, so day arithmetic never crosses DST.

DateTime addDays(DateTime date, int days) =>
    DateTime.utc(date.year, date.month, date.day + days);

/// The day the stats count from: [today], or tomorrow when a workout has that
/// date. That happens after flying west over midnight, and the workout has to
/// keep counting.
DateTime trainingDay(Iterable<Workout> workouts, DateTime today) {
  final tomorrow = addDays(today, 1);
  return workouts.any((w) => w.date == tomorrow) ? tomorrow : today;
}

/// The workouts of [day]'s week, and one dated the day after; see
/// [trainingDay].
Iterable<Workout> trainedInWeek(Iterable<Workout> workouts, DateTime day) => {
  ...workoutsInWeek(workouts, day),
  ...workouts.where((w) => w.date == addDays(day, 1)),
};

/// The same for [day]'s month.
Iterable<Workout> trainedInMonth(Iterable<Workout> workouts, DateTime day) => {
  ...workoutsInMonth(workouts, day),
  ...workouts.where((w) => w.date == addDays(day, 1)),
};

/// The Monday of [date]'s week.
DateTime weekStart(DateTime date) => addDays(date, 1 - date.weekday);

/// The week's Monday as 'yyyy-MM-dd'.
String weekKey(DateTime date) =>
    const DateOnlyConverter().toJson(weekStart(date));

List<Workout> workoutsInWeek(Iterable<Workout> workouts, DateTime day) {
  final start = weekStart(day);
  return [
    for (final w in workouts)
      if (weekStart(w.date) == start) w,
  ];
}

List<Workout> workoutsInMonth(Iterable<Workout> workouts, DateTime day) => [
  for (final w in workouts)
    if (w.date.year == day.year && w.date.month == day.month) w,
];

/// Workouts in the [n] days ending on [today], both ends included.
List<Workout> lastDays(Iterable<Workout> workouts, DateTime today, int n) {
  final first = addDays(today, 1 - n);
  return [
    for (final w in workouts)
      if (!w.date.isBefore(first) && !w.date.isAfter(today)) w,
  ];
}

int workoutDaysInWeek(Iterable<Workout> workouts, DateTime day) =>
    {for (final w in workoutsInWeek(workouts, day)) w.date}.length;

/// Consecutive workout days up to [today], or up to yesterday when today has
/// no workout yet.
int currentStreak(Iterable<Workout> workouts, DateTime today) {
  final days = {for (final w in workouts) w.date};
  var day = days.contains(today) ? today : addDays(today, -1);
  var streak = 0;
  while (days.contains(day)) {
    streak++;
    day = addDays(day, -1);
  }
  return streak;
}

int longestStreak(Iterable<Workout> workouts) {
  final days = {for (final w in workouts) w.date}.toList()..sort();
  var longest = 0;
  var streak = 0;
  for (var i = 0; i < days.length; i++) {
    streak = i > 0 && days[i] == addDays(days[i - 1], 1) ? streak + 1 : 1;
    if (streak > longest) longest = streak;
  }
  return longest;
}
