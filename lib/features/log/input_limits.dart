// What the log form accepts. The limits are generous, past any human best:
// they only stop typos (800 for 80) from setting records and medals.

const maxWeightKg = 600;
const maxReps = 1000;
const maxHoldHours = 5;
const maxDistanceKm = 500;

/// One meter. A pasted speck of a distance has no pace to show.
const minDistanceKm = 0.001;
const maxDurationHours = 48;

/// Running only: 2:00 /km is faster than the sprint world records.
const minRunPaceSecondsPerKm = 120;
