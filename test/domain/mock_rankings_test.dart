import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/mock_rankings.dart';
import 'package:horsepower/domain/records.dart' show lowerIsBetter;
import 'package:horsepower/domain/user_stats.dart';

RankingPerson _person(
  String name, {
  Map<RecordType, double> values = const {},
  Gender gender = Gender.male,
  WeightClass weight = WeightClass.from90to100,
  AgeGroup age = AgeGroup.from30to34,
}) => (
  name: (en: name, ko: name),
  gender: gender,
  weightClass: weight,
  ageGroup: age,
  tint: 0,
  outfit: const {},
  values: values,
);

final RankingPerson _me = _person('me', values: {RecordType.benchE1rm: 120});

void main() {
  test('500 people, all values, every group, unique names', () {
    expect(mockPopulation, hasLength(500));
    expect({for (final p in mockPopulation) p.name.en}, hasLength(500));
    expect({
      for (final p in mockPopulation) (p.gender, p.weightClass, p.ageGroup),
    }, hasLength(2 * WeightClass.values.length * AgeGroup.values.length));
    for (final p in mockPopulation) {
      expect(
        p.values.keys.toSet(),
        RecordType.values.toSet().difference({
          for (final t in RecordType.values) ?t.lifted,
        }),
      );
      expect(p.values.values.every((v) => v > 0), isTrue);
      expect(p.outfit.entries.every((e) => e.value.slot == e.key), isTrue);
      expect(
        p.values[RecordType.powerliftingTotal],
        p.values[RecordType.benchE1rm]! +
            p.values[RecordType.squatE1rm]! +
            p.values[RecordType.deadliftE1rm]!,
      );
    }
  });

  test('order: times ascending, the rest descending', () {
    for (final type in RecordType.values) {
      final values = [for (final r in rank(type, me: _me).rows) r.value];
      final sorted = [...values]..sort();
      expect(
        values,
        lowerIsBetter(type) ? sorted : sorted.reversed,
        reason: type.name,
      );
    }
    expect(RecordType.values.where(lowerIsBetter), [
      RecordType.fastestMile,
      RecordType.fastest5k,
    ]);
  });

  test('times that read the same share a rank', () {
    final r = rank(
      RecordType.fastest5k,
      me: _person('me', values: {RecordType.fastest5k: 1739.45}),
      people: [
        _person('a', values: {RecordType.fastest5k: 1739}),
        _person('b', values: {RecordType.fastest5k: 1740}),
      ],
    );
    expect([for (final row in r.rows) row.rank], [1, 1, 3]);
  });

  test('what reads the same in miles shares a rank', () {
    List<int> ranks({double km = 1}) => [
      for (final row in rank(
        RecordType.longestRun,
        me: _person('me', values: {RecordType.longestRun: 5}),
        people: [
          _person('a', values: {RecordType.longestRun: 5.01}),
        ],
        km: km,
      ).rows)
        row.rank,
    ];
    expect(ranks(), [1, 2]);
    // Both are 3.11 mi.
    expect(ranks(km: 1.609344), [1, 1]);
  });

  test('ties share a rank and people without a value are left out', () {
    final r = rank(
      RecordType.benchE1rm,
      me: _me,
      people: [
        _person('a', values: {RecordType.benchE1rm: 100}),
        _person('b', values: {RecordType.benchE1rm: 130}),
        _person('c', values: {RecordType.benchE1rm: 120}),
        _person('none'),
      ],
    );
    expect([for (final x in r.rows) x.person.name.en], ['b', 'me', 'c', 'a']);
    expect([for (final x in r.rows) x.rank], [1, 2, 2, 4]);
    expect(r.total, 4);
    expect(r.mine!.rank, 2);
    expect(r.status, MyRankStatus.ranked);
  });

  test('no record or outside the filter leaves me out', () {
    final none = rank(RecordType.squatE1rm, me: _me);
    expect(none.status, MyRankStatus.noRecord);
    expect(none.mine, isNull);
    expect(none.total, 500);
    final outside = rank(RecordType.benchE1rm, me: _me, gender: Gender.female);
    expect(outside.status, MyRankStatus.outsideFilter);
    expect(outside.rows.any((r) => r.isMe), isFalse);
  });

  test('every filter combination matches a brute-force count', () {
    for (final g in [null, ...Gender.values]) {
      for (final w in [null, ...WeightClass.values]) {
        for (final a in [null, ...AgeGroup.values]) {
          final matching = [...mockPopulation, _me].where(
            (p) =>
                (g == null || p.gender == g) &&
                (w == null || p.weightClass == w) &&
                (a == null || p.ageGroup == a),
          );
          final r = rank(
            RecordType.benchE1rm,
            me: _me,
            gender: g,
            weightClass: w,
            ageGroup: a,
          );
          expect(r.total, matching.length, reason: '$g $w $a');
          if (r.mine != null) {
            final better = matching.where(
              (p) => p.values[RecordType.benchE1rm]! > 120,
            );
            expect(r.mine!.rank, better.length + 1, reason: '$g $w $a');
          }
        }
      }
    }
  });

  test('120 kg bench under 4 filters keeps one Strength division', () {
    final stats = UserStats(
      id: 's',
      strength: 86,
      cardio: 1,
      endurance: 1,
      consistency: 1,
      volume: 1,
      muscleBalance: 1,
      overall: 30,
      computedAt: DateTime(2026),
    );
    final results = [
      for (final (g, w, a) in [
        (Gender.male, WeightClass.from90to100, AgeGroup.from30to34),
        (Gender.male, WeightClass.from90to100, null),
        (Gender.male, null, null),
        (null, null, null),
      ])
        (
          rank(
            RecordType.benchE1rm,
            me: _me,
            gender: g,
            weightClass: w,
            ageGroup: a,
          ),
          Division.fromScore(statScore(RecordType.benchE1rm, stats)),
        ),
    ];
    expect({for (final (r, _) in results) r.total}, hasLength(4));
    expect({for (final (_, d) in results) d}, {Division.platinum});
  });
}
