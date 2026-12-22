import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/profile.dart';

void main() {
  test('WeightClass.fromKg boundaries', () {
    expect(WeightClass.fromKg(49.9), WeightClass.under50);
    expect(WeightClass.fromKg(50), WeightClass.from50to60);
    expect(WeightClass.fromKg(59.9), WeightClass.from50to60);
    expect(WeightClass.fromKg(60), WeightClass.from60to70);
    expect(WeightClass.fromKg(119.9), WeightClass.from110to120);
    expect(WeightClass.fromKg(120), WeightClass.from120);
  });

  test('Division.fromScore boundaries and ranges', () {
    const edges = [20, 40, 60, 80, 100, 120, 150];
    for (var i = 0; i < edges.length; i++) {
      expect(Division.fromScore(edges[i] - 1), Division.values[i]);
      expect(Division.fromScore(edges[i]), Division.values[i + 1]);
      expect(Division.values[i].maxScore, edges[i] - 1);
    }
    expect(Division.fromScore(0), Division.rookie);
    expect(Division.fromScore(-5), Division.rookie);
    expect(Division.fromScore(10000), Division.legend);
    expect(Division.legend.maxScore, isNull);
    expect(Division.legend.next, isNull);
    expect(Division.gold.next, Division.platinum);
  });

  test('AgeGroup.fromAge boundaries', () {
    expect(AgeGroup.fromAge(17), AgeGroup.under18);
    expect(AgeGroup.fromAge(18), AgeGroup.from18to24);
    expect(AgeGroup.fromAge(24), AgeGroup.from18to24);
    expect(AgeGroup.fromAge(25), AgeGroup.from25to29);
    expect(AgeGroup.fromAge(49), AgeGroup.from45to49);
    expect(AgeGroup.fromAge(50), AgeGroup.from50to59);
    expect(AgeGroup.fromAge(59), AgeGroup.from50to59);
    expect(AgeGroup.fromAge(60), AgeGroup.from60);
  });

  test('Profile getters and MuscleGroup count', () {
    final p = Profile(
      id: '00000000-0000-4000-8000-000000000001',
      name: 'A',
      gender: Gender.male,
      age: 18,
      heightCm: 180,
      weightKg: 50,
      goal: TrainingGoal.health,
      trainingExperience: TrainingExperience.beginner,
      createdAt: DateTime.utc(2026),
    );
    expect(p.weightClass, WeightClass.from50to60);
    expect(p.ageGroup, AgeGroup.from18to24);
    expect(MuscleGroup.values.length, 11);
  });
}
