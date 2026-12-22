import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/home/sample_home_data.dart';
import 'package:material_ui/material_ui.dart';

typedef Ranker = ({Bilingual name, double kg, Color tint});

/// Everything the Rankings screen shows. Sample data for now; a repository
/// replaces [rankingsDataProvider] later.
class RankingsData {
  const RankingsData({
    required this.category,
    required this.gender,
    required this.weightClass,
    required this.ageGroup,
    required this.yourRank,
    required this.totalUsers,
    required this.yourKg,
    required this.top,
  });

  /// Initial selections. Every value below is for this category only.
  final RecordType category;
  final Gender gender;
  final WeightClass weightClass;
  final AgeGroup ageGroup;
  final int yourRank;
  final int totalUsers;
  final double yourKg;

  /// Best first.
  final List<Ranker> top;
}

final rankingsDataProvider = Provider<RankingsData>(
  (ref) => const RankingsData(
    category: RecordType.benchPress,
    gender: Gender.male,
    weightClass: WeightClass.from90to100,
    ageGroup: AgeGroup.from30to34,
    yourRank: 24,
    totalUsers: 1042,
    yourKg: 120,
    top: [
      (name: (en: 'IronK', ko: 'IronK'), kg: 180, tint: Color(0xFF3D8BFF)),
      (name: (en: 'Atlas', ko: 'Atlas'), kg: 175, tint: Color(0xFF2BE4F5)),
      (name: (en: 'Hyunwoo', ko: '현우'), kg: 170, tint: Color(0xFF3DDC97)),
      (
        name: (en: 'PowerJay', ko: 'PowerJay'),
        kg: 165,
        tint: Color(0xFFD9803F),
      ),
      (name: (en: 'HorseKing', ko: '마력왕'), kg: 160, tint: Color(0xFFFF4FD8)),
    ],
  ),
);
