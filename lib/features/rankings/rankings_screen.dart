import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/rankings/sample_rankings_data.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/asset_slot.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:horsepower/shared/profile_labels.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

String _categoryName(AppLocalizations l, RecordType t) => switch (t) {
  RecordType.benchPress => l.benchPress,
  RecordType.squat => l.squat,
  RecordType.deadlift => l.deadlift,
  RecordType.powerliftingTotal => l.rankingsTotal,
  RecordType.fastestMile => l.rankingsMile,
  RecordType.fastest5k => l.rankings5k,
  RecordType.mostWeeklyDistance => l.distance,
  RecordType.longestStreak => l.rankingsStreak,
  RecordType.longestRun => l.longestRun,
  RecordType.mostWeeklyVolume => l.rankingsVolume,
};

/// Mockup order, then the two categories it lacks.
const List<RecordType> _categories = [
  RecordType.benchPress,
  RecordType.squat,
  RecordType.deadlift,
  RecordType.powerliftingTotal,
  RecordType.fastestMile,
  RecordType.fastest5k,
  RecordType.mostWeeklyDistance,
  RecordType.longestStreak,
  RecordType.longestRun,
  RecordType.mostWeeklyVolume,
];

const _rankAccent = Color(0xFFD99BFF);

class RankingsScreen extends ConsumerStatefulWidget {
  const RankingsScreen({super.key});

  @override
  ConsumerState<RankingsScreen> createState() => _RankingsScreenState();
}

class _RankingsScreenState extends ConsumerState<RankingsScreen> {
  // Unset means the sample's initial selection; a null filter means "All".
  RecordType? _category;
  late Gender? _gender = ref.read(rankingsDataProvider).gender;
  late WeightClass? _weight = ref.read(rankingsDataProvider).weightClass;
  late AgeGroup? _age = ref.read(rankingsDataProvider).ageGroup;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final data = ref.watch(rankingsDataProvider);
    final category = _category ?? data.category;
    // The sample only has values for its own category.
    String value(double kg) => category == data.category ? l.kgValue(kg) : '–';
    const gap = SizedBox(height: AppSpacing.md);
    return ColoredBox(
      key: const Key('rankings'),
      color: AppColors.bg,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            12,
            AppSpacing.md,
            12,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Title(),
              gap,
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                child: Row(
                  children: [
                    for (final c in _categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: _Chip(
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
                rank: data.yourRank,
                total: data.totalUsers,
                category: _categoryName(l, category),
                value: value(data.yourKg),
              ),
              gap,
              _Table(
                category: _categoryName(l, category),
                top: data.top,
                value: value,
              ),
            ],
          ),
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

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: NeonFrame(
        accent: selected ? AppColors.primary : AppColors.outline,
        fill: selected ? AppColors.primaryDim : AppColors.panel,
        radius: AppRadius.control,
        strokeWidth: selected ? 1.5 : 1,
        glowAlpha: 0.4,
        glow: selected,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.control),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontSize: 13,
                      color: AppColors.text,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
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
  const _Avatar({required this.tint, this.size = 34});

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
                AssetSlotName.character.path,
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

class _YourRank extends StatelessWidget {
  const _YourRank({
    required this.rank,
    required this.total,
    required this.category,
    required this.value,
  });

  final int rank;
  final int total;
  final String category;
  final String value;

  @override
  Widget build(BuildContext context) {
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
    return NeonFrame(
      accent: _rankAccent,
      fill: const Color(0xFF2A1552),
      radius: AppRadius.control,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            const ExcludeSemantics(
              child: CustomPaint(size: Size(32, 26), painter: _CrownPainter()),
            ),
            const SizedBox(width: AppSpacing.md),
            const _Avatar(tint: _rankAccent, size: 48),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  line(l.rankingsYourRank, bold, Alignment.centerLeft),
                  line(
                    '#${number.format(rank)} / ${number.format(total)}',
                    t.bodyMedium,
                    Alignment.centerLeft,
                  ),
                ],
              ),
            ),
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

class _Table extends StatelessWidget {
  const _Table({
    required this.category,
    required this.top,
    required this.value,
  });

  final String category;
  final List<Ranker> top;
  final String Function(double kg) value;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    final scale = MediaQuery.textScalerOf(context).scale(1);
    // Medal (28) plus the rank number beside it.
    final rankWidth = 32 + 14 * scale;
    const muted = TextStyle(color: AppColors.textMuted);
    const bold = TextStyle(fontWeight: FontWeight.w800, fontSize: 15);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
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
        const SizedBox(height: AppSpacing.sm),
        NeonFrame(
          accent: AppColors.outline,
          radius: AppRadius.control,
          strokeWidth: 1,
          glow: false,
          child: Column(
            children: [
              for (var i = 0; i < top.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.outline),
                MergeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        SizedBox(width: rankWidth, child: _Rank(i + 1)),
                        const SizedBox(width: AppSpacing.sm),
                        _Avatar(tint: top[i].tint),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            ko ? top[i].name.ko : top[i].name.en,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(value(top[i].kg), maxLines: 1, style: bold),
                      ],
                    ),
                  ),
                ),
              ],
            ],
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
