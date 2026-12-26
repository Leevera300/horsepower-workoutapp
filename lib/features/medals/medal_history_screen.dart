import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/medal_store.dart';
import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/item_name.dart';
import 'package:horsepower/shared/medal_balance_pill.dart';
import 'package:horsepower/shared/medal_reason.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/report_failure.dart';
import 'package:horsepower/shared/whole_words.dart';
import 'package:horsepower/shared/won.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

String _keep(BuildContext context, String s) =>
    Localizations.localeOf(context).languageCode == 'ko' ? keepAll(s) : s;

/// Free and bought medals, the packs to buy, and every change so far.
class MedalHistoryScreen extends ConsumerWidget {
  const MedalHistoryScreen({this.item, super.key});

  /// What the user came to buy without enough medals. The screen closes with
  /// true once there are enough.
  final CharacterItem? item;

  Future<void> _buy(
    BuildContext context,
    WidgetRef ref,
    MedalPack pack, {
    required bool enough,
  }) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.panel,
        scrollable: true,
        title: Text(
          _keep(context, l.medalBuyConfirmTitle(pack.medals, pack.bonus)),
        ),
        content: Text(
          _keep(
            context,
            '${l.medalBuyConfirmBody(formatWon(l, pack.price), pack.bonus)}\n'
            '${l.proTestNote}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('medalBuyConfirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.characterBuy),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;
    try {
      await ref.read(medalStoreProvider).buy(pack);
      messenger.showSnackBar(
        SnackBar(content: Text(l.medalBought(pack.medals + pack.bonus))),
      );
      if (context.mounted && enough) {
        Navigator.pop(context, true);
      }
    } on Object catch (e, stack) {
      reportFailure(e, stack, messenger, l.actionFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final date = DateFormat.yMMMd(locale.toString());
    final number = NumberFormat.decimalPattern(locale.toString());
    String k(String s) => _keep(context, s);
    final ledger = ref.watch(ledgerProvider).value ?? const [];
    final entries = ledger.reversed.toList();
    final split = ref.watch(medalSplitProvider);
    final balance = ref.watch(medalBalanceProvider);
    final short = item == null ? 0 : item!.price - balance;
    bool enough(MedalPack p) => short > 0 && p.medals + p.bonus >= short;
    final smallest = MedalPack.values.where(enough).firstOrNull;
    final muted = t.bodySmall?.copyWith(color: AppColors.textMuted);

    Widget share(String key, String label, int medals) => Expanded(
      child: MergeSemantics(
        child: Column(
          children: [
            Text(label, style: muted),
            Text(
              number.format(medals),
              key: Key(key),
              style: t.titleLarge?.copyWith(
                color: AppColors.medalGold,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.transactionHistory)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Center(child: MedalBalancePill(balance: balance)),
            const SizedBox(height: AppSpacing.md),
            PanelCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      share('medalsFree', l.medalsFree, split.free),
                      share('medalsPaid', l.medalsPaid, split.paid),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    k(l.medalSpendNote),
                    textAlign: TextAlign.center,
                    style: muted,
                  ),
                ],
              ),
            ),
            if (split.owed > 0)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: Text(
                  k(l.medalHistoryOwed(split.owed)),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            PanelCard(
              accent: AppColors.medalGold,
              title: l.medalBuyTitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (short > 0)
                    Text(
                      k(
                        l.medalItemShort(
                          itemName(l, item!.id),
                          item!.price,
                          short,
                        ),
                      ),
                      key: const Key('medalItemShort'),
                    ),
                  for (final pack in MedalPack.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.stars, color: AppColors.medalGold),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                WholeWords(
                                  Text(
                                    k(l.medalPackSize(pack.medals, pack.bonus)),
                                    style: t.titleMedium,
                                  ),
                                ),
                                WholeWords(
                                  Text(
                                    k(
                                      l.medalPackBonus(
                                        pack.bonus * 100 ~/ pack.medals,
                                      ),
                                    ),
                                    style: t.bodySmall?.copyWith(
                                      color: AppColors.medalGold,
                                    ),
                                  ),
                                ),
                                if (pack == smallest)
                                  WholeWords(
                                    Text(
                                      k(l.medalPackEnough),
                                      style: t.bodySmall?.copyWith(
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          NeonOutlinedButton(
                            key: Key('medalPack_${pack.name}'),
                            label: formatWon(l, pack.price),
                            semanticLabel:
                                '${l.medalPackSize(pack.medals, pack.bonus)}: '
                                '${formatWon(l, pack.price)}',
                            onPressed: () =>
                                _buy(context, ref, pack, enough: enough(pack)),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(k(l.proTestNote), style: muted),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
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
                                  if (paidPart(e) case final paid when paid > 0)
                                    Text(
                                      l.medalSpentSplit(-e.amount - paid, paid),
                                      style: muted,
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
