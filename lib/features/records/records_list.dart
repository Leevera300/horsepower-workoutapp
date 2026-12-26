import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/personal_record.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:horsepower/shared/record_format.dart';
import 'package:horsepower/shared/status_chip.dart';
import 'package:material_ui/material_ui.dart';

/// Each estimate right under the lift it belongs to.
const List<RecordType> _all = [
  RecordType.benchPress,
  RecordType.benchE1rm,
  RecordType.squat,
  RecordType.squatE1rm,
  RecordType.deadlift,
  RecordType.deadliftE1rm,
  RecordType.powerliftingTotal,
  RecordType.fastestMile,
  RecordType.fastest5k,
  RecordType.longestRun,
  RecordType.mostWeeklyDistance,
  RecordType.longestStreak,
  RecordType.mostWeeklyVolume,
];

/// One card per record type with its standing value, or "No record yet".
class RecordsList extends ConsumerWidget {
  const RecordsList({this.types = _all, super.key});

  final List<RecordType> types;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(standingRecordsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, type) in types.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          _RecordCard(type: type, record: records[type]),
        ],
      ],
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.type, required this.record});

  final RecordType type;
  final PersonalRecord? record;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    String k(String s) => ko ? keepAll(s) : s;
    final muted = t.bodySmall?.copyWith(color: AppColors.textMuted);
    final r = record;
    final previous = r?.previousValue;
    return MergeSemantics(
      key: ValueKey(type),
      child: NeonFrame(
        glowAlpha: 0.2,
        radius: AppRadius.control,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(k(recordName(l, type)), style: t.labelLarge),
                    if (r == null)
                      Text(k(l.noRecordYet), style: muted)
                    else
                      Text(
                        MaterialLocalizations.of(context)
                            .formatShortDate(r.achievedOn),
                        style: muted,
                      ),
                    if (previous != null)
                      Text(
                        k(
                          l.recordsPrevious(
                            formatRecordValue(l, type, previous),
                          ),
                        ),
                        style: muted,
                      ),
                  ],
                ),
              ),
              if (r != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatRecordValue(l, type, r.value),
                          maxLines: 1,
                          style: t.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (r.isEstimate)
                        StatusChip(
                          label: l.recordsEstimated,
                          status: ChipStatus.trained,
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
