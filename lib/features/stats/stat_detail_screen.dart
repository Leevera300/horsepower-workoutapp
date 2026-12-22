import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/home/home_data.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/features/records/records_list.dart';
import 'package:horsepower/features/stats/progress_chart.dart';
import 'package:horsepower/features/stats/stat_keys.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/neon_progress_bar.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:material_ui/material_ui.dart';

class StatDetailScreen extends ConsumerWidget {
  const StatDetailScreen({required this.statKey, super.key});

  final String statKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final key = statKeys.contains(statKey) ? statKey : 'overall';
    final score = statScore(ref.watch(homeDataProvider).stats, key);
    final records = statRecords(key);
    const gap = SizedBox(height: AppSpacing.md);
    return Scaffold(
      appBar: AppBar(title: Text(l.statTitle(key))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            12,
            AppSpacing.sm,
            12,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ScorePanel(statKey: key, score: score),
              gap,
              ProgressChart(statKey: key),
              if (records.isNotEmpty) ...[
                gap,
                Text(
                  l.relatedRecords,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: AppSpacing.sm),
                RecordsList(types: records),
              ],
              // These two have no record of their own.
              if (key == 'muscleBalance') ...[
                gap,
                NeonButton(
                  icon: Icons.accessibility_new,
                  label: l.muscleMap,
                  onPressed: () => context.push('/muscle-map'),
                ),
              ],
              if (key == 'overall') ...[
                gap,
                NeonButton(
                  icon: Icons.emoji_events_outlined,
                  label: l.records,
                  onPressed: () => context.push('/records'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ScorePanel extends StatelessWidget {
  const _ScorePanel({required this.statKey, required this.score});

  final String statKey;
  final int score;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    String k(String s) => ko ? keepAll(s) : s;
    final division = Division.fromScore(score);
    final next = division.next;
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('$score', maxLines: 1, style: t.displayLarge),
                ),
              ),
              const SizedBox(width: AppSpacing.xl),
              Column(
                children: [
                  ExcludeSemantics(
                    child: DivisionBadge(division, dimension: 72),
                  ),
                  Text(
                    divisionName(l, division),
                    style: t.titleMedium?.copyWith(
                      color: AppColors.division(division),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (next == null)
            Text(l.statsTopDivision, textAlign: TextAlign.center)
          else ...[
            Text(
              k(l.nextDivisionLabel(divisionName(l, next), next.minScore)),
              textAlign: TextAlign.center,
              style: t.labelMedium?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.sm),
            NeonProgressBar(
              value:
                  (score - division.minScore) /
                  (next.minScore - division.minScore),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              k(
                l.statPointsNeeded(
                  next.minScore - score,
                  l.statTitle(statKey),
                  divisionName(l, next),
                ),
              ),
              key: const Key('statPointsNeeded'),
              textAlign: TextAlign.center,
              style: t.titleMedium?.copyWith(color: AppColors.medalGold),
            ),
          ],
        ],
      ),
    );
  }
}
