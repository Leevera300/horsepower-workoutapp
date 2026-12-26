enum MuscleGroup {
  chest,
  back,
  shoulders,
  biceps,
  triceps,
  quads,
  hamstrings,
  glutes,
  calves,
  core,
  cardio,
}

enum Division {
  rookie(0),
  bronze(20),
  silver(40),
  gold(60),
  platinum(80),
  diamond(100),
  elite(120),
  legend(150);

  Division(this.minScore);

  /// Lowest overall/stat score in this division.
  final int minScore;

  /// Highest score in this division; null for the uncapped Legend.
  int? get maxScore =>
      index == values.length - 1 ? null : values[index + 1].minScore - 1;

  /// The next division up, or null at Legend.
  Division? get next => index == values.length - 1 ? null : values[index + 1];

  static Division fromScore(int score) =>
      values.lastWhere((d) => score >= d.minScore, orElse: () => rookie);
}

enum Gender { male, female, other }

enum TrainingGoal { strength, muscle, endurance, weightLoss, health }

enum TrainingExperience { beginner, intermediate, advanced }

enum Equipment {
  fullGym,
  barbell,
  dumbbells,
  machines,
  pullUpBar,
  kettlebells,
  bands,
  bodyweight,
  treadmill,
}

enum ExerciseTracking { weightReps, distanceTime, bodyweight }

enum WeightClass {
  under50,
  from50to60,
  from60to70,
  from70to80,
  from80to90,
  from90to100,
  from100to110,
  from110to120,
  from120;

  /// Lower bound inclusive, upper bound exclusive. The margin is half of the
  /// 0.1 lb that weights are typed and shown in, so 110.2 lb counts as 50 kg.
  static WeightClass fromKg(double weightKg) {
    final kg = weightKg + 0.023;
    if (kg < 50) return under50;
    if (kg >= 120) return from120;
    return values[1 + (kg - 50) ~/ 10];
  }
}

enum AgeGroup {
  under18,
  from18to24,
  from25to29,
  from30to34,
  from35to39,
  from40to44,
  from45to49,
  from50to59,
  from60;

  /// Lower bound inclusive, upper bound exclusive.
  static AgeGroup fromAge(int age) {
    if (age < 18) return under18;
    if (age < 25) return from18to24;
    if (age < 50) return values[2 + (age - 25) ~/ 5];
    if (age < 60) return from50to59;
    return from60;
  }
}

enum ExerciseCategory { push, pull, legs, core, cardio }

/// The three lifts behind the strength stat and powerlifting total.
enum StrengthLift { bench, squat, deadlift }

enum RecordType {
  benchPress, // value: kg
  squat, // kg
  deadlift, // kg
  powerliftingTotal, // kg, of the three one-rep maxes below
  fastestMile, // seconds
  fastest5k, // seconds
  longestRun, // km
  mostWeeklyDistance, // km
  longestStreak, // days
  mostWeeklyVolume, // kg volume
  // The weight one repetition would allow, from any number of reps. They drive
  // the strength stat, the powerlifting total and the lift rankings.
  benchE1rm, // kg
  squatE1rm, // kg
  deadliftE1rm; // kg

  bool get isOneRepMax =>
      this == benchE1rm || this == squatE1rm || this == deadliftE1rm;

  /// The lifted weight that belongs to an estimate.
  RecordType? get lifted => switch (this) {
    benchE1rm => benchPress,
    squatE1rm => squat,
    deadliftE1rm => deadlift,
    _ => null,
  };
}

enum MedalReason {
  workoutLogged,
  multiExerciseBonus,
  personalRecordBonus,
  weeklyThreeWorkouts,
  weeklyAllMuscles,
  weeklyFiveKm,
  sevenDayStreak,
  workoutDouble,
  adBonus,
  medalPurchase,
  medalPackBonus,
  shopPurchase,
  reversal,
}

/// The colours some clothes also come in.
enum ItemColor { crimson, ocean, emerald, rose, gold }

enum CharacterSlot {
  shirt,
  shorts,
  shoes,
  gloves,
  belt,
  background,
  badge,
  frame,
}
