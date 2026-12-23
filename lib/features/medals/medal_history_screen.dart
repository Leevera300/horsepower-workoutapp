import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/medal_balance_pill.dart';
import 'package:horsepower/shared/medal_reason.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class MedalHistoryScreen extends ConsumerWidget {
  const MedalHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final date = DateFormat.yMMMd(locale.toString());
    final number = NumberFormat.decimalPattern(locale.toString());
    String k(String s) => locale.languageCode == 'ko' ? keepAll(s) : s;
    final ledger = ref.watch(ledgerProvider).value ?? const [];
    final entries = ledger.reversed.toList();
    return Scaffold(
      appBar: AppBar(title: Text(l.transactionHistory)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Center(
              child: MedalBalancePill(balance: ref.watch(medalBalanceProvider)),
            ),
            if (ref.watch(ledgerSumProvider) case final sum when sum < 0)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: Text(
                  k(l.medalHistoryOwed(-sum)),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Text(
                  k(l.medalHistoryEmpty),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              )
            else
              PanelCard(
                child: Column(
                  children: [
                    for (final (i, e) in entries.indexed) ...[
                      if (i > 0) const Divider(height: AppSpacing.xl),
                      MergeSemantics(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    k(medalReasonText(l, e)),
                                    style: t.labelLarge,
                                  ),
                                  Text(
                                    date.format(e.createdAt.toLocal()),
                                    style: t.bodySmall?.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Text(
                              '${e.amount > 0 ? '+' : ''}'
                              '${number.format(e.amount)}',
                              style: t.titleMedium?.copyWith(
                                color: e.amount > 0
                                    ? AppColors.medalGold
                                    : AppColors.warning,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
