import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/pro_membership.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/report_failure.dart';
import 'package:horsepower/shared/workout_format.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

String proPlanName(AppLocalizations l, ProPlan plan) => switch (plan) {
  ProPlan.monthly => l.proPlanMonthly,
  ProPlan.yearly => l.proPlanYearly,
};

String _price(AppLocalizations l, ProPlan plan) {
  final won = NumberFormat.currency(
    locale: l.localeName,
    symbol: '₩',
    decimalDigits: 0,
  ).format(plan.price);
  return switch (plan) {
    ProPlan.monthly => l.proPricePerMonth(won),
    ProPlan.yearly => l.proPricePerYear(won),
  };
}

String _switchLabel(AppLocalizations l, ProPlan to) => switch (to) {
  ProPlan.monthly => l.proSwitchMonthly,
  ProPlan.yearly => l.proSwitchYearly,
};

/// What a year costs less than twelve months.
final int _yearlySaving =
    100 - (ProPlan.yearly.price * 100 / (ProPlan.monthly.price * 12)).round();

/// What Pro gives, and buying or cancelling it.
class ProScreen extends ConsumerStatefulWidget {
  const ProScreen({super.key});

  @override
  ConsumerState<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends ConsumerState<ProScreen> {
  ProPlan _plan = ProPlan.monthly;

  String _k(String s) =>
      Localizations.localeOf(context).languageCode == 'ko' ? keepAll(s) : s;

  Future<void> _run(
    Future<void> Function(ProMembershipNotifier pro) change,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).actionFailed;
    refreshToday(ref);
    try {
      await change(ref.read(proMembershipProvider.notifier));
    } on Object catch (e, stack) {
      reportFailure(e, stack, messenger, failed);
    }
  }

  /// Asks with a dialog; closing it means no.
  Future<bool> _ask({
    required String title,
    required String body,
    required String no,
    required String yes,
    required Key yesKey,
    Color? yesColor,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.panel,
        scrollable: true,
        title: Text(_k(title)),
        content: Text(_k(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(no),
          ),
          TextButton(
            key: yesKey,
            style: TextButton.styleFrom(foregroundColor: yesColor),
            onPressed: () => Navigator.pop(context, true),
            child: Text(yes),
          ),
        ],
      ),
    );
    return mounted && (confirmed ?? false);
  }

  Future<void> _cancel(ProMembership pro) async {
    final l = AppLocalizations.of(context);
    if (await _ask(
      title: l.proCancelTitle,
      body: l.proCancelBody(formatDate(context, pro.until)),
      no: l.proKeep,
      yes: l.proCancel,
      yesKey: const Key('proCancelConfirm'),
      yesColor: AppColors.warning,
    )) {
      await _run((p) => p.cancel());
    }
  }

  Future<void> _switch(ProMembership pro, ProPlan next) async {
    final l = AppLocalizations.of(context);
    if (await _ask(
      title: _switchLabel(l, next),
      body: l.proSwitchBody(formatDate(context, pro.until), _price(l, next)),
      no: MaterialLocalizations.of(context).cancelButtonLabel,
      yes: l.proSwitchConfirm,
      yesKey: const Key('proSwitchConfirm'),
    )) {
      await _run((p) => p.switchTo(next));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final pro = ref.watch(proMembershipProvider);
    final other = pro?.plan == ProPlan.monthly
        ? ProPlan.yearly
        : ProPlan.monthly;
    final muted = t.bodySmall?.copyWith(color: AppColors.textMuted);
    const gap = SizedBox(height: AppSpacing.md);

    Widget benefit(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, color: AppColors.medalGold),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(_k(text), style: t.bodyMedium)),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.proTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            const SizedBox(height: AppSpacing.sm),
            const Icon(
              Icons.workspace_premium,
              size: 56,
              color: AppColors.medalGold,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _k(pro == null ? l.proHeadline : l.proActive),
              textAlign: TextAlign.center,
              style: t.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            PanelCard(
              accent: AppColors.medalGold,
              title: l.proBenefits,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  benefit(Icons.block, l.proBenefitNoAds),
                  benefit(Icons.military_tech, l.proBenefitDouble),
                  benefit(Icons.card_giftcard, l.proBenefitBonus),
                  benefit(Icons.auto_awesome, l.proBenefitCoach),
                  const SizedBox(height: AppSpacing.sm),
                  Text(_k(l.proFair), style: muted),
                ],
              ),
            ),
            gap,
            if (pro == null)
              PanelCard(
                title: l.proChoose,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final plan in ProPlan.values) ...[
                      _PlanTile(
                        plan: plan,
                        selected: plan == _plan,
                        onTap: () => setState(() => _plan = plan),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    Text(_k(l.proRenewNote), style: muted),
                    gap,
                    NeonButton(
                      key: const Key('proStart'),
                      icon: Icons.workspace_premium,
                      label: l.proStart,
                      onPressed: () => _run((p) => p.subscribe(_plan)),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _k(l.proTestNote),
                      textAlign: TextAlign.center,
                      style: muted,
                    ),
                  ],
                ),
              )
            else
              PanelCard(
                title: l.proYourPlan,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(proPlanName(l, pro.plan), style: t.titleMedium),
                    Text(_price(l, pro.plan)),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _k(
                        pro.cancelled
                            ? l.proEndsOn(formatDate(context, pro.until))
                            : pro.next != null
                            ? l.proSwitchesOn(
                                formatDate(context, pro.until),
                                _price(l, pro.next!),
                              )
                            : l.proRenewsOn(formatDate(context, pro.until)),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(_k(l.proTestNote), style: muted),
                    gap,
                    if (pro.cancelled)
                      NeonButton(
                        key: const Key('proResume'),
                        label: l.proKeep,
                        onPressed: () => _run((p) => p.resume()),
                      )
                    else ...[
                      if (pro.next != null)
                        NeonButton(
                          key: const Key('proSwitchUndo'),
                          label: l.proSwitchUndo,
                          onPressed: () => _run((p) => p.resume()),
                        )
                      else
                        NeonButton(
                          key: const Key('proSwitch'),
                          label: _switchLabel(l, other),
                          onPressed: () => _switch(pro, other),
                        ),
                      const SizedBox(height: AppSpacing.sm),
                      NeonOutlinedButton(
                        key: const Key('proCancel'),
                        label: l.proCancel,
                        onPressed: () => _cancel(pro),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    // Goes away with the test purchases (#36).
                    TextButton(
                      key: const Key('proEndNow'),
                      onPressed: () => _run((p) => p.endNow()),
                      child: Text(l.proEndNow, textAlign: TextAlign.center),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  final ProPlan plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final color = selected ? AppColors.primary : AppColors.outline;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: AppColors.panelRaised,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: color, width: selected ? 2 : 1),
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: ListTile(
          key: Key('proPlan-${plan.name}'),
          leading: Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? AppColors.primary : AppColors.textMuted,
          ),
          title: Text(switch (plan) {
            ProPlan.monthly => l.proMonthly,
            ProPlan.yearly => l.proYearly,
          }),
          subtitle: Text(_price(l, plan)),
          trailing: plan == ProPlan.yearly
              ? Text(
                  l.proSave(_yearlySaving),
                  style: const TextStyle(
                    color: AppColors.medalGold,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : null,
          onTap: onTap,
        ),
      ),
    );
  }
}
