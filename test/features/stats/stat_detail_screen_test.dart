import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/user_stats.dart';
import 'package:horsepower/features/home/home_data.dart';
import 'package:horsepower/features/stats/progress_chart.dart';
import 'package:horsepower/features/stats/stat_detail_screen.dart';
import 'package:horsepower/features/stats/stat_keys.dart';
import 'package:material_ui/material_ui.dart';

import '../screen_harness.dart';

UserStats _stats(int strength, DateTime at, {int overall = 66}) => UserStats(
  id: '${at.toIso8601String()}-$strength',
  strength: strength,
  cardio: 40,
  endurance: 30,
  consistency: 20,
  volume: 10,
  muscleBalance: 5,
  overall: overall,
  computedAt: at,
);

Override _home(int strength) => homeDataProvider.overrideWithValue(
  HomeData(
    stats: _stats(strength, DateTime(2026, 12, 3)),
    medals: 0,
    daysDone: const {},
    recentWorkoutName: (en: '', ko: ''),
    recentWorkoutMuscles: const [],
    trained: const [],
    missed: MuscleGroup.values,
  ),
);

final List<UserStats> _snapshots = [
  _stats(60, DateTime(2026, 11, 20, 9)),
  _stats(70, DateTime(2026, 12, 1, 9)),
  _stats(86, DateTime(2026, 12, 1, 18)),
];

void main() {
  test('the last snapshot of a day wins', () {
    final days = dailySnapshots(_snapshots);
    expect([for (final d in days) d.stats.strength], [60, 86]);
    expect(days.last.day, DateTime.utc(2026, 12));
  });

  for (final (lang, scale, width) in layouts) {
    testWidgets('fits $lang x$scale w$width', (tester) async {
      await pumpScreen(
        tester,
        const StatDetailScreen(statKey: 'strength'),
        lang: lang,
        scale: scale,
        width: width,
        snapshots: _snapshots,
        overrides: [_home(86)],
      );
      expect(tester.takeException(), isNull);
      await scrollThrough(tester);
    });
  }

  for (final (lang, sentence) in [
    ('en', 'You need +14 Strength points to reach Diamond'),
    ('ko', '다이아몬드까지 근력 +14점이 필요해요'),
  ]) {
    testWidgets('Strength 86 in $lang', (tester) async {
      await pumpScreen(
        tester,
        const StatDetailScreen(statKey: 'strength'),
        lang: lang,
        overrides: [_home(86)],
      );
      expect(textWith(sentence), findsOneWidget);
    });
  }

  testWidgets('only its own records, and an empty chart', (tester) async {
    await pumpScreen(tester, const StatDetailScreen(statKey: 'cardio'));
    expect(find.byKey(const ValueKey(RecordType.fastestMile)), findsOneWidget);
    expect(find.byKey(const ValueKey(RecordType.fastest5k)), findsOneWidget);
    expect(find.byKey(const ValueKey(RecordType.benchPress)), findsNothing);
    expect(find.byKey(const Key('progressChart')), findsNothing);
    expect(textWith('No history yet'), findsOneWidget);
  });

  testWidgets('Legend has no next division and shows the score', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const StatDetailScreen(statKey: 'strength'),
      overrides: [_home(212)],
    );
    expect(find.text('212'), findsOneWidget);
    expect(find.text('Top division'), findsOneWidget);
    expect(find.byKey(const Key('statPointsNeeded')), findsNothing);
  });

  for (final key in statKeys) {
    testWidgets('$key opens with its chart', (tester) async {
      await pumpScreen(
        tester,
        StatDetailScreen(statKey: key),
        snapshots: _snapshots,
      );
      expect(find.byKey(const Key('progressChart')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a tapped point says its day and score', (tester) async {
    await pumpScreen(
      tester,
      const StatDetailScreen(statKey: 'overall'),
      snapshots: [_stats(40, DateTime(2026, 12, 1, 18))],
    );
    final data = tester
        .widget<LineChart>(find.byKey(const Key('progressChart')))
        .data;
    expect(data.lineTouchData.enabled, isTrue);
    final line = data.lineBarsData.single;
    final items = data.lineTouchData.touchTooltipData.getTooltipItems([
      LineBarSpot(line, 0, line.spots.single),
    ]);
    expect(items.single!.text, 'Dec 1\n${line.spots.single.y.round()}');
  });

  testWidgets('chart dates carry the year across years', (tester) async {
    await pumpScreen(
      tester,
      const StatDetailScreen(statKey: 'strength'),
      snapshots: [
        _stats(40, DateTime(2025, 12, 2, 18)),
        _stats(86, DateTime(2026, 12, 1, 18)),
      ],
      overrides: [_home(86)],
    );
    expect(find.text('Dec 2, 2025'), findsOneWidget);
    expect(find.text('Dec 1, 2026'), findsOneWidget);
  });
}
