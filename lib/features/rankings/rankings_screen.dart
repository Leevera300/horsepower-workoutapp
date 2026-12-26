import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/preferences.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/mock_rankings.dart';
import 'package:horsepower/features/rankings/my_ranking.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/character_stage.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:horsepower/shared/neon_chip.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:horsepower/shared/profile_labels.dart';
import 'package:horsepower/shared/record_format.dart';
import 'package:horsepower/shared/units.dart';
import 'package:horsepower/shared/whole_words.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

String _keep(BuildContext context, String s) =>
    Localizations.localeOf(context).languageCode == 'ko' ? keepAll(s) : s;

String _categoryName(AppLocalizations l, RecordType t) => switch (t) {
  RecordType.benchE1rm => l.benchPress,
  RecordType.squatE1rm => l.squat,
  RecordType.deadliftE1rm => l.deadlift,
  RecordType.powerliftingTotal => l.rankingsTotal,
  RecordType.fastestMile => l.rankingsMile,
  RecordType.fastest5k => l.rankings5k,
  RecordType.mostWeeklyDistance => l.rankingsWeeklyDistance,
  RecordType.longestStreak => l.rankingsStreak,
  RecordType.longestRun => l.longestRun,
  RecordType.mostWeeklyVolume => l.rankingsVolume,
  // Not ranked: the lifts compare by one-rep max.
  RecordType.benchPress ||
  RecordType.squat ||
  RecordType.deadlift => recordName(l, t),
};

/// [_categoryName] where there is room to say that a lift is a one-rep max.
String _valueName(AppLocalizations l, RecordType t) => t.isOneRepMax
    ? recordName(l, t)
    : t == RecordType.powerliftingTotal
    ? l.rankingsTotalE1rm
    : _categoryName(l, t);

/// The total first, then mockup order and the two categories it lacks.
const List<RecordType> _categories = [
  RecordType.powerliftingTotal,
  RecordType.benchE1rm,
  RecordType.squatE1rm,
  RecordType.deadliftE1rm,
  RecordType.fastestMile,
  RecordType.fastest5k,
  RecordType.mostWeeklyDistance,
  RecordType.longestStreak,
  RecordType.longestRun,
  RecordType.mostWeeklyVolume,
];

/// What the total adds up.
const List<RecordType> _lifts = [
  RecordType.benchE1rm,
  RecordType.squatE1rm,
  RecordType.deadliftE1rm,
];

const _rankAccent = Color(0xFFD99BFF);

/// Indexed by a person's tint.
const _tints = [
  Color(0xFF3D8BFF),
  Color(0xFF2BE4F5),
  Color(0xFF3DDC97),
  Color(0xFFD9803F),
  Color(0xFFFF4FD8),
  Color(0xFF9B6BFF),
];

class RankingsScreen extends ConsumerStatefulWidget {
  const RankingsScreen({super.key});

  @override
  ConsumerState<RankingsScreen> createState() => _RankingsScreenState();
}

class _RankingsScreenState extends ConsumerState<RankingsScreen> {
  RecordType _category = _categories.first;
  // Filters start at my own groups; null means "All".
  late RankingPerson _me = ref.read(myRankingProvider);
  late Gender? _gender = _filterFor(_me.gender);
  late WeightClass? _weight = _me.weightClass;
  late AgeGroup? _age = _me.ageGroup;

  /// The sample athletes are only male or female.
  static Gender? _filterFor(Gender g) => g == Gender.other ? null : g;

  /// A filter still on my old group moves with a profile change.
  void _follow(RankingPerson me) {
    if (_gender == _filterFor(_me.gender)) _gender = _filterFor(me.gender);
    if (_weight == _me.weightClass) _weight = me.weightClass;
    if (_age == _me.ageGroup) _age = me.ageGroup;
    _me = me;
  }

  Ranking _rank(AppLocalizations l, RecordType category) => rank(
    category,
    me: _me,
    gender: _gender,
    weightClass: _weight,
    ageGroup: _age,
    kg: l.units.kg,
    km: l.units.km,
  );

  void _open(RankingPerson person, {required bool isMe}) {
    final l = AppLocalizations.of(context);
    final group = [
      if (_gender case final g?) genderName(l, g),
      if (_weight case final w?) weightClassName(l, w),
      if (_age case final a?) ageGroupName(l, a),
    ].join(' · ');
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.panel,
      builder: (_) => _PersonSheet(
        person,
        figure: isMe ? ref.read(figureProvider) : figureOf(person.gender),
        group: group.isEmpty ? l.rankingsAll : group,
        ranks: [
          for (final c in _categories)
            () {
              final ranking = _rank(l, c);
              return (
                category: c,
                row: ranking.rows.where((r) => r.person == person).firstOrNull,
                total: ranking.total,
              );
            }(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final me = ref.watch(myRankingProvider);
    _follow(me);
    final stats = ref.watch(statsProvider);
    final category = _category;
    final ranking = _rank(l, category);
    final myValue = me.values[category];
    final missing = _lifts.where((c) => me.values[c] == null);
    const gap = SizedBox(height: AppSpacing.md);
    return ColoredBox(
      key: const Key('rankings'),
      color: AppColors.bg,
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, AppSpacing.md, 12, 0),
              sliver: SliverList.list(
                children: [
                  const _Title(),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _keep(context, l.rankingsSampleNote),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textMuted),
                  ),
                  gap,
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    child: Row(
                      children: [
                        for (final c in _categories)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: NeonChip(
                              label: _categoryName(l, c),
                              selected: c == category,
                              onTap: () => setState(() => _category = c),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: AppSpacing.sm,
                    children: [
                      _Filter<Gender>(
                        label: l.gender,
                        values: Gender.values,
                        selected: _gender,
                        name: (g) => genderName(l, g),
                        onChanged: (g) => setState(() => _gender = g),
                      ),
                      _Filter<WeightClass>(
                        label: l.rankingsWeight,
                        values: WeightClass.values,
                        selected: _weight,
                        name: (w) => weightClassName(l, w),
                        onChanged: (w) => setState(() => _weight = w),
                      ),
                      _Filter<AgeGroup>(
                        label: l.age,
                        values: AgeGroup.values,
                        selected: _age,
                        name: (a) => ageGroupName(l, a),
                        onChanged: (a) => setState(() => _age = a),
                      ),
                    ],
                  ),
                  gap,
                  _YourRank(
                    status: ranking.status,
                    rank: ranking.mine?.rank,
                    total: ranking.total,
                    category: _valueName(l, category),
                    noRecord: category != RecordType.powerliftingTotal
                        ? l.noRecordYet
                        : missing.length == _lifts.length
                        ? l.rankingsNeedsAllLifts
                        : l.rankingsMissingLifts(
                            [for (final c in missing) _categoryName(l, c)]
                                .join(', '),
                          ),
                    onTap: () => _open(me, isMe: true),
                    value: myValue == null
                        ? '–'
                        : formatRecordValue(l, category, myValue),
                    division: Division.fromScore(statScore(category, stats)),
                  ),
                  gap,
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, AppSpacing.xl),
              sliver: _Table(
                category: _valueName(l, category),
                type: category,
                rows: ranking.rows,
                onTap: (row) => _open(row.person, isMe: row.isMe),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.emoji_events,
          color: AppColors.medalGold,
          size: 34,
          shadows: [Shadow(color: AppColors.medalGold, blurRadius: 14)],
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Semantics(
            header: true,
            child: Text(
              AppLocalizations.of(context).rankings,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    );
  }
}

/// A neon pill that opens a menu of "All" plus every value.
class _Filter<T extends Enum> extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.values,
    required this.selected,
    required this.name,
    required this.onChanged,
  });

  final String label;
  final List<T> values;
  final T? selected;
  final String Function(T) name;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final all = AppLocalizations.of(context).rankingsAll;
    final style = Theme.of(context).textTheme.labelSmall!;
    final current = selected == null ? all : name(selected!);
    // Menu entries are indexes because a null value means "dismissed".
    return PopupMenuButton<int>(
      tooltip: label,
      color: AppColors.panelRaised,
      position: PopupMenuPosition.under,
      initialValue: selected == null ? 0 : selected!.index + 1,
      onSelected: (i) => onChanged(i == 0 ? null : values[i - 1]),
      itemBuilder: (_) => [
        for (var i = 0; i <= values.length; i++)
          CheckedPopupMenuItem(
            value: i,
            checked: i == (selected == null ? 0 : selected!.index + 1),
            child: Text(i == 0 ? all : name(values[i - 1])),
          ),
      ],
      child: NeonFrame(
        accent: AppColors.outline,
        radius: AppRadius.control,
        strokeWidth: 1,
        glow: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.only(left: 8, right: 3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      text: '$label: ',
                      style: const TextStyle(color: AppColors.textMuted),
                      children: [
                        TextSpan(
                          text: current,
                          style: const TextStyle(color: AppColors.text),
                        ),
                      ],
                    ),
                    style: style,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(Icons.expand_more, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Head of the character sprite in a tinted circle.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.figure, required this.tint, this.size = 34});

  final Figure figure;
  final Color tint;
  final double size;

  @override
  Widget build(BuildContext context) {
    // The head in the 512x768 sprite: a 250px square at (122, 62).
    final s = size / 250;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color.lerp(AppColors.bg, tint, 0.3),
        ),
        foregroundDecoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: tint, width: 1.5),
        ),
        child: Stack(
          children: [
            Positioned(
              left: -122 * s,
              top: -62 * s,
              width: 512 * s,
              height: 768 * s,
              child: Image.asset(
                'assets/images/character/${figure.name}/base.png',
                fit: BoxFit.fill,
                errorBuilder: (_, _, _) => Align(
                  // Centre of the visible circle within the oversized box.
                  alignment: const Alignment(-0.04, -0.52),
                  child: Icon(Icons.person, size: size * 0.7, color: tint),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _YourRank extends ConsumerWidget {
  const _YourRank({
    required this.status,
    required this.rank,
    required this.total,
    required this.category,
    required this.noRecord,
    required this.value,
    required this.division,
    required this.onTap,
  });

  final MyRankStatus status;

  /// Set only when [status] is ranked.
  final int? rank;
  final int total;
  final String category;

  /// Shown while I have no value.
  final String noRecord;
  final String value;
  final Division division;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    final bold = t.titleMedium?.copyWith(fontWeight: FontWeight.w800);
    Widget line(String s, TextStyle? style, Alignment a) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: a,
      child: Text(s, maxLines: 1, style: style),
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: NeonFrame(
          key: const Key('rankingsMine'),
          accent: _rankAccent,
          fill: const Color(0xFF2A1552),
          radius: AppRadius.control,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.control),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    const ExcludeSemantics(
                      child: CustomPaint(
                        size: Size(32, 26),
                        painter: _CrownPainter(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    _Avatar(
                      figure: ref.watch(figureProvider),
                      tint: _rankAccent,
                      size: 48,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          line(l.rankingsYourRank, bold, Alignment.centerLeft),
                          if (status == MyRankStatus.noRecord)
                            WholeWords(
                              Text(
                                _keep(context, noRecord),
                                style: t.bodyMedium,
                              ),
                            )
                          else
                            line(
                              status == MyRankStatus.ranked
                                  ? '#${number.format(rank)} / ${number.format(total)}'
                                  : l.rankingsOutside,
                              t.bodyMedium,
                              Alignment.centerLeft,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    DivisionBadge(division, dimension: 40),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          line(category, t.bodyMedium, Alignment.centerRight),
                          line(value, bold, Alignment.centerRight),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = AppColors.medalGold;
    canvas
      ..drawPath(
        Path()
          ..moveTo(w * 0.14, h * 0.72)
          ..lineTo(w * 0.06, h * 0.26)
          ..lineTo(w * 0.31, h * 0.48)
          ..lineTo(w * 0.5, h * 0.1)
          ..lineTo(w * 0.69, h * 0.48)
          ..lineTo(w * 0.94, h * 0.26)
          ..lineTo(w * 0.86, h * 0.72)
          ..close(),
        paint,
      )
      ..drawRect(Rect.fromLTRB(w * 0.14, h * 0.8, w * 0.86, h * 0.96), paint);
    for (final (x, y) in [(0.06, 0.22), (0.5, 0.08), (0.94, 0.22)]) {
      canvas.drawCircle(Offset(w * x, h * y), w * 0.07, paint);
    }
  }

  @override
  bool shouldRepaint(_CrownPainter oldDelegate) => false;
}

class _Table extends ConsumerWidget {
  const _Table({
    required this.category,
    required this.type,
    required this.rows,
    required this.onTap,
  });

  final String category;
  final RecordType type;
  final List<RankRow> rows;
  final ValueChanged<RankRow> onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    final scale = MediaQuery.textScalerOf(context).scale(1);
    // Medal (28) plus the rank number beside it.
    final rankWidth = 32 + 14 * scale;
    const muted = TextStyle(color: AppColors.textMuted);
    const bold = TextStyle(fontWeight: FontWeight.w800, fontSize: 15);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  SizedBox(
                    width: rankWidth,
                    child: const Text(
                      '#',
                      textAlign: TextAlign.center,
                      style: muted,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(l.rankingsUser, style: muted)),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      category,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (rows.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                l.rankingsEmpty,
                textAlign: TextAlign.center,
                style: muted,
              ),
            ),
          )
        else
          DecoratedSliver(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.outline),
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            sliver: DecoratedSliver(
              decoration: BoxDecoration(
                color: AppColors.panel,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              sliver: SliverList.separated(
                itemCount: rows.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.outline),
                itemBuilder: (context, i) {
                  final row = rows[i];
                  final name = row.person.name;
                  return MergeSemantics(
                    child: Semantics(
                      button: true,
                      selected: row.isMe,
                      child: Material(
                        key: row.isMe ? const Key('rankingsMyRow') : null,
                        color: row.isMe
                            ? AppColors.primaryDim
                            : Colors.transparent,
                        child: InkWell(
                          onTap: () => onTap(row),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: rankWidth,
                                  child: _Rank(row.rank),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                _Avatar(
                                  figure: row.isMe
                                      ? ref.watch(figureProvider)
                                      : figureOf(row.person.gender),
                                  tint: _tints[row.person.tint],
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Text(
                                    ko ? name.ko : name.en,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: row.isMe ? bold : null,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  formatRecordValue(l, type, row.value),
                                  maxLines: 1,
                                  style: bold,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// Plain number, with a gold, silver or bronze medal for the top three.
class _Rank extends StatelessWidget {
  const _Rank(this.rank);

  final int rank;

  @override
  Widget build(BuildContext context) {
    final color = switch (rank) {
      1 => AppColors.medalGold,
      2 => AppColors.division(Division.silver),
      3 => AppColors.division(Division.bronze),
      _ => null,
    };
    final number = Text(
      '$rank',
      maxLines: 1,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: rank == 1 ? color : AppColors.text,
      ),
    );
    if (color == null) return Center(child: number);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        ExcludeSemantics(
          child: Icon(
            Icons.workspace_premium,
            key: Key('medal$rank'),
            color: color,
            size: 28,
          ),
        ),
        number,
      ],
    );
  }
}

/// One person: how they dress their character, and their place in each
/// category within the board's filters.
class _PersonSheet extends StatelessWidget {
  const _PersonSheet(
    this.person, {
    required this.figure,
    required this.group,
    required this.ranks,
  });

  final RankingPerson person;
  final Figure figure;
  final String group;

  /// A null row means no record in that category.
  final List<({RecordType category, RankRow? row, int total})> ranks;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    final muted = t.bodySmall?.copyWith(color: AppColors.textMuted);
    return SafeArea(
      child: SingleChildScrollView(
        key: const Key('rankingsPerson'),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    ko ? person.name.ko : person.name.en,
                    style: t.headlineSmall,
                  ),
                ),
                const CloseButton(),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            CharacterStage(
              person.outfit,
              figure: figure,
              width: 220,
              height: 240,
              characterHeight: 210,
              feet: 14,
              badgeSize: 40,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              _keep(context, l.rankingsAmong(group)),
              textAlign: TextAlign.center,
              style: muted,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final (:category, :row, :total) in ranks)
              MergeSemantics(
                key: ValueKey(category),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: WholeWords(
                          Text(_keep(context, _valueName(l, category))),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          switch (person.values[category]) {
                            null => '–',
                            final v => formatRecordValue(l, category, v),
                          },
                          textAlign: TextAlign.end,
                          style: muted,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        flex: 3,
                        child: Text(
                          row == null ? '–' : '#${row.rank} / $total',
                          textAlign: TextAlign.end,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
