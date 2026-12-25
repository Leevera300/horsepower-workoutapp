import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/user_stats.dart';

/// The `statKey` values of `/stat/:statKey`.
const statKeys = [
  'overall',
  'strength',
  'cardio',
  'endurance',
  'consistency',
  'volume',
  'muscleBalance',
];

int statScore(UserStats s, String key) => switch (key) {
  'strength' => s.strength,
  'cardio' => s.cardio,
  'endurance' => s.endurance,
  'consistency' => s.consistency,
  'volume' => s.volume,
  'muscleBalance' => s.muscleBalance,
  _ => s.overall,
};

/// The records that belong to a stat.
List<RecordType> statRecords(String key) => switch (key) {
  'strength' => const [
    RecordType.benchPress,
    RecordType.squat,
    RecordType.deadlift,
    RecordType.powerliftingTotal,
  ],
  'cardio' => const [RecordType.fastestMile, RecordType.fastest5k],
  'endurance' => const [RecordType.longestRun, RecordType.mostWeeklyDistance],
  'consistency' => const [RecordType.longestStreak],
  'volume' => const [RecordType.mostWeeklyVolume],
  _ => const [],
};
