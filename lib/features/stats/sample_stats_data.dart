import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/home/sample_home_data.dart';

/// Everything the Stats screen shows.
class StatsData {
  const StatsData({required this.home, required this.prs});

  /// Scores and division come from the same sample as Home.
  final HomeData home;
  final List<({RecordType type, double kg})> prs;
}

/// Sample data; a repository replaces this later.
final statsDataProvider = Provider<StatsData>(
  (ref) => StatsData(
    home: ref.watch(homeDataProvider),
    prs: const [
      (type: RecordType.benchPress, kg: 120),
      (type: RecordType.squat, kg: 160),
      (type: RecordType.deadlift, kg: 190),
    ],
  ),
);
