import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/mock_rankings.dart';

/// My profile and records as the Rankings screen ranks them. Sample data for
/// now; the database replaces [myRankingProvider] later.
final myRankingProvider = Provider<RankingPerson>(
  (ref) => const (
    name: (en: 'Horsepower', ko: '마력'),
    gender: Gender.male,
    weightClass: WeightClass.from90to100,
    ageGroup: AgeGroup.from30to34,
    tint: 0,
    values: {
      RecordType.benchPress: 120,
      RecordType.squat: 160,
      RecordType.deadlift: 190,
      RecordType.powerliftingTotal: 470,
    },
  ),
);
