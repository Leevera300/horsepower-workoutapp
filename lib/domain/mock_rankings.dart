// A generated, clearly fictional population for the Rankings screen until
// there are real users. Pure Dart; the same seed every run.
import 'dart:math' as math;

import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/character_catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/user_stats.dart';

const mockPopulationSize = 500;

/// The values hold one-rep maxes for the lifts, and their sum as the total.
typedef RankingPerson = ({
  ({String en, String ko}) name,
  Gender gender,
  WeightClass weightClass,
  AgeGroup ageGroup,
  int tint,
  Map<CharacterSlot, CharacterItem> outfit,
  Map<RecordType, double> values,
});

typedef RankRow = ({int rank, RankingPerson person, double value, bool isMe});

enum MyRankStatus { ranked, noRecord, outsideFilter }

class Ranking {
  const Ranking({required this.rows, required this.status, this.mine});

  /// Best first; tied values share a rank.
  final List<RankRow> rows;
  final MyRankStatus status;

  /// My row when [status] is ranked.
  final RankRow? mine;

  int get total => rows.length;
}

/// [value] in steps of what is shown, so that equal texts share a rank.
/// See formatRecordValue.
int _shown(
  RecordType type,
  double value, {
  required double kg,
  required double km,
}) => switch (type) {
  RecordType.fastestMile ||
  RecordType.fastest5k ||
  RecordType.longestStreak => value.round(),
  RecordType.longestRun ||
  RecordType.mostWeeklyDistance => (value / km * 100).round(),
  _ => (value / kg * 10).round(),
};

bool lowerIsBetter(RecordType type) =>
    type == RecordType.fastestMile || type == RecordType.fastest5k;

/// The stat score whose division belongs to [category].
int statScore(RecordType category, UserStats s) => switch (category) {
  RecordType.benchPress ||
  RecordType.squat ||
  RecordType.deadlift ||
  RecordType.powerliftingTotal ||
  RecordType.benchE1rm ||
  RecordType.squatE1rm ||
  RecordType.deadliftE1rm => s.strength,
  RecordType.fastestMile || RecordType.fastest5k => s.cardio,
  RecordType.longestRun || RecordType.mostWeeklyDistance => s.endurance,
  RecordType.longestStreak => s.consistency,
  RecordType.mostWeeklyVolume => s.volume,
};

/// [category] among [people] and [me]; a null filter means all. People without
/// a value for the category are left out. [kg] and [km] are the size of the
/// units the values are shown in.
Ranking rank(
  RecordType category, {
  required RankingPerson me,
  Gender? gender,
  WeightClass? weightClass,
  AgeGroup? ageGroup,
  List<RankingPerson>? people,
  double kg = 1,
  double km = 1,
}) {
  bool matches(RankingPerson p) =>
      (gender == null || p.gender == gender) &&
      (weightClass == null || p.weightClass == weightClass) &&
      (ageGroup == null || p.ageGroup == ageGroup);

  final entries =
      <({RankingPerson person, double value, int shown, int order})>[];
  void add(RankingPerson p, int order) {
    final value = p.values[category];
    if (value != null && matches(p)) {
      entries.add((
        person: p,
        value: value,
        shown: _shown(category, value, kg: kg, km: km),
        order: order,
      ));
    }
  }

  // Order -1 puts me first among equal values.
  add(me, -1);
  final others = people ?? mockPopulation;
  for (var i = 0; i < others.length; i++) {
    add(others[i], i);
  }
  final sign = lowerIsBetter(category) ? 1 : -1;
  entries.sort((a, b) {
    final c = sign * a.shown.compareTo(b.shown);
    return c != 0 ? c : a.order.compareTo(b.order);
  });

  final rows = <RankRow>[];
  RankRow? mine;
  for (var i = 0; i < entries.length; i++) {
    final e = entries[i];
    final tied = i > 0 && e.shown == entries[i - 1].shown;
    final row = (
      rank: tied ? rows.last.rank : i + 1,
      person: e.person,
      value: e.value,
      isMe: e.order < 0,
    );
    rows.add(row);
    if (row.isMe) mine = row;
  }
  return Ranking(
    rows: rows,
    mine: mine,
    status: me.values[category] == null
        ? MyRankStatus.noRecord
        : mine == null
        ? MyRankStatus.outsideFilter
        : MyRankStatus.ranked,
  );
}

final List<RankingPerson> mockPopulation = List.unmodifiable(_generate(2026));

const _adjectives = [
  ('Iron', '강철'),
  ('Turbo', '터보'),
  ('Neon', '네온'),
  ('Pixel', '픽셀'),
  ('Mighty', '천하장사'),
  ('Swift', '번개'),
  ('Cosmic', '우주'),
  ('Lucky', '행운'),
  ('Sleepy', '졸린'),
  ('Spicy', '매운맛'),
  ('Midnight', '한밤'),
  ('Rocket', '로켓'),
  ('Granite', '바위'),
  ('Sunny', '햇살'),
  ('Protein', '단백질'),
  ('Thunder', '천둥'),
];

const _animals = [
  ('Tiger', '호랑이'),
  ('Bear', '곰'),
  ('Wolf', '늑대'),
  ('Otter', '수달'),
  ('Panda', '판다'),
  ('Falcon', '매'),
  ('Rhino', '코뿔소'),
  ('Rabbit', '토끼'),
  ('Whale', '고래'),
  ('Gorilla', '고릴라'),
  ('Turtle', '거북이'),
  ('Dragon', '용'),
  ('Penguin', '펭귄'),
  ('Buffalo', '들소'),
  ('Cheetah', '치타'),
  ('Squirrel', '다람쥐'),
];

const List<Gender> _genders = [Gender.male, Gender.female];

/// Nearly everyone wears a shirt and shorts, fewer the rest.
Map<CharacterSlot, CharacterItem> _outfit(math.Random random) {
  final outfit = <CharacterSlot, CharacterItem>{};
  for (final slot in CharacterSlot.values) {
    final basic = slot == CharacterSlot.shirt || slot == CharacterSlot.shorts;
    if (random.nextDouble() < (basic ? 0.95 : 0.5)) {
      final items = characterCatalog.where((i) => i.slot == slot).toList();
      outfit[slot] = items[random.nextInt(items.length)];
    }
  }
  return Map.unmodifiable(outfit);
}

List<RankingPerson> _generate(int seed) {
  final random = math.Random(seed);
  // Apart, so that a new item in the shop never changes anyone's numbers.
  final style = math.Random(seed + 1);
  double between(double low, double high) =>
      low + random.nextDouble() * (high - low);
  // Roughly normal in -1..1.
  double spread() =>
      (random.nextDouble() + random.nextDouble() + random.nextDouble()) / 1.5 -
      1;
  double toStep(double v, double step) => (v / step).round() * step;

  // Every gender x weight class x age group once, then the common ones.
  final groups = [
    for (final g in _genders)
      for (final w in WeightClass.values)
        for (final a in AgeGroup.values) (g, w, a),
  ];
  while (groups.length < mockPopulationSize) {
    final g = random.nextDouble() < 0.6 ? Gender.male : Gender.female;
    final typical = g == Gender.male ? 4 : 2;
    final w = (typical + spread() * 4).round().clamp(0, 8);
    final a = (3 + spread() * 5).round().clamp(0, 8);
    groups.add((g, WeightClass.values[w], AgeGroup.values[a]));
  }

  // Distinct name pairs, shuffled.
  final names = [
    for (var i = 0; i < _adjectives.length * _animals.length; i++) i,
  ]..shuffle(random);

  return [
    for (var i = 0; i < mockPopulationSize; i++)
      () {
        final (gender, weight, age) = groups[i];
        final male = gender == Gender.male;

        // Names repeat after 256 people, so later ones carry a number.
        final pair = names[i % names.length];
        final (adjEn, adjKo) = _adjectives[pair ~/ _animals.length];
        final (animalEn, animalKo) = _animals[pair % _animals.length];
        final suffix = i < names.length ? '' : '${i - names.length + 2}';
        final english = '$adjEn$animalEn$suffix';
        final korean = random.nextBool();

        final bodyKg = 45.0 + 10 * weight.index;
        final ageFactor = const [
          0.75,
          0.95,
          1.0,
          1.0,
          0.96,
          0.92,
          0.87,
          0.8,
          0.68,
        ][age.index];
        final strong = 1 + spread() * 0.6;
        final fit = 1 + spread() * 0.4;

        final baseBench =
            (male ? 90 : 48) * math.pow(bodyKg / 75, 0.67) * ageFactor * strong;
        double lift(double factor) =>
            toStep(baseBench * factor * between(0.92, 1.08), 2.5);
        final bench = lift(1);
        final squat = lift(1.35);
        final deadlift = lift(1.6);

        final heavy = 1 + math.max(0, bodyKg - (male ? 75 : 60)) * 0.004;
        final mile = ((male ? 450 : 520) * heavy / ageFactor / fit)
            .roundToDouble();
        final longestRun = toStep(
          9 * ageFactor * fit * fit / heavy * between(0.5, 1.6),
          0.1,
        );

        return (
          name: (en: english, ko: korean ? '$adjKo$animalKo$suffix' : english),
          gender: gender,
          weightClass: weight,
          ageGroup: age,
          tint: random.nextInt(6),
          outfit: _outfit(style),
          values: Map<RecordType, double>.unmodifiable({
            RecordType.benchE1rm: bench,
            RecordType.squatE1rm: squat,
            RecordType.deadliftE1rm: deadlift,
            RecordType.powerliftingTotal: bench + squat + deadlift,
            RecordType.fastestMile: mile,
            RecordType.fastest5k: (mile * 3.35 * between(0.97, 1.05))
                .roundToDouble(),
            RecordType.longestRun: longestRun,
            RecordType.mostWeeklyDistance: toStep(
              longestRun * between(1.4, 3.2),
              0.1,
            ),
            RecordType.longestStreak:
                (2 + math.pow(random.nextDouble(), 3) * 150).floorToDouble(),
            RecordType.mostWeeklyVolume: toStep(
              (bench + squat + deadlift) * between(15, 45),
              10,
            ),
          }),
        );
      }(),
  ];
}
