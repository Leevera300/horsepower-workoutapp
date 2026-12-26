import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/profile.dart';

/// Streams close synchronously, so widget tests leave no pending timers.
AppDatabase memoryDatabase([QueryExecutor? executor]) => AppDatabase(
  DatabaseConnection(
    executor ?? NativeDatabase.memory(),
    closeStreamsSynchronously: true,
  ),
);

final sampleProfile = Profile(
  id: 'profile-1',
  name: 'Alex',
  gender: Gender.male,
  age: 30,
  heightCm: 178,
  weightKg: 92,
  goal: TrainingGoal.strength,
  trainingExperience: TrainingExperience.intermediate,
  equipment: [Equipment.barbell, Equipment.pullUpBar],
  createdAt: DateTime.utc(2026, 12, 1, 9, 30),
);
