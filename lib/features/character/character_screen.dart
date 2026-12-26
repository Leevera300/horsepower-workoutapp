import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/preferences.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/ad_reward_service.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/shop_service.dart';
import 'package:horsepower/domain/ad_rewards.dart';
import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/character_catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:horsepower/features/ads/ad_reward_card.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/character_stage.dart';
import 'package:horsepower/shared/data_gate.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:horsepower/shared/item_art.dart';
import 'package:horsepower/shared/item_name.dart';
import 'package:horsepower/shared/medal_balance_pill.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:horsepower/shared/report_failure.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
import 'package:horsepower/shared/slot_name.dart';
import 'package:material_ui/material_ui.dart';

enum CharacterTab { appearance, owned, shop }

/// Held outside the screen so that `/medal-shop` can open the Shop.
final characterTabProvider =
    NotifierProvider<CharacterTabNotifier, CharacterTab>(
      CharacterTabNotifier.new,
    );

class CharacterTabNotifier extends Notifier<CharacterTab> {
  @override
  CharacterTab build() => CharacterTab.appearance;

  // Passed around as a callback, which a setter cannot be.
  // ignore: use_setters_to_change_properties
  void select(CharacterTab tab) => state = tab;
}

const _gap = 10.0;

String _keep(BuildContext context, String s) =>
    Localizations.localeOf(context).languageCode == 'ko' ? keepAll(s) : s;

class CharacterScreen extends ConsumerWidget {
  const CharacterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final tab = ref.watch(characterTabProvider);
    final wardrobe = ref.watch(wardrobeProvider);
    const gap = SizedBox(height: _gap);
    return ColoredBox(
      key: const Key('character'),
      color: AppColors.bg,
      child: DataGate(
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, AppSpacing.sm, 12, _gap),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(medals: ref.watch(medalBalanceProvider)),
                gap,
                SegmentedTabs<CharacterTab>(
                  options: [
                    (CharacterTab.appearance, l.characterAppearance),
                    (CharacterTab.owned, l.owned),
                    (CharacterTab.shop, l.characterShop),
                  ],
                  selected: tab,
                  onChanged: ref.read(characterTabProvider.notifier).select,
                ),
                gap,
                Center(
                  child: LayoutBuilder(
                    builder: (context, box) => CharacterStage(
                      wardrobe.equipped,
                      key: const Key('characterStage'),
                      // Wider than this, the cover-cropped art no longer lines
                      // up with the feet.
                      width: math.min(box.maxWidth, 400),
                      height: 300,
                      characterHeight: 222,
                      // Puts the feet on the platform in the background art.
                      feet: 27,
                      badgeSize: 56,
                    ),
                  ),
                ),
                gap,
                const _NameCard(),
                gap,
                switch (tab) {
                  CharacterTab.appearance => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (availableFigures.length > 1) ...[
                        SegmentedTabs<Figure>(
                          key: const Key('figureChoice'),
                          options: [
                            (Figure.male, l.characterFigureMale),
                            (Figure.female, l.characterFigureFemale),
                          ],
                          selected: ref.watch(figureProvider),
                          onChanged: ref.read(figureProvider.notifier).set,
                        ),
                        gap,
                      ],
                      _SlotGrid(wardrobe),
                    ],
                  ),
                  CharacterTab.owned => _OwnedList(wardrobe),
                  CharacterTab.shop => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [const _DailyBonus(), gap, _ShopList(wardrobe)],
                  ),
                },
                gap,
                NeonButton(
                  icon: Icons.history,
                  label: l.transactionHistory,
                  onPressed: () => context.push('/medal-history'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.medals});

  final int medals;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.shield_outlined, size: 28),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  l.character,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        MedalBalancePill(
          balance: medals,
          onTap: () => context.push('/medal-history'),
        ),
      ],
    );
  }
}

class _NameCard extends ConsumerWidget {
  const _NameCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final name = ref.watch(profileProvider).value?.name ?? '';
    final div = Division.fromScore(ref.watch(statsProvider).overall);
    return NeonFrame(
      accent: AppColors.outline,
      glow: false,
      strokeWidth: 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.xs,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: l.characterEditName,
                  onPressed: () => context.push('/settings/profile'),
                ),
              ],
            ),
            Row(
              children: [
                ExcludeSemantics(child: DivisionBadge(div)),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l.characterDivision(divisionName(l, div)),
                    style: t.titleMedium?.copyWith(
                      color: AppColors.division(div),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One tile per slot: what is worn there, or empty.
class _SlotGrid extends StatelessWidget {
  const _SlotGrid(this.wardrobe);

  final Wardrobe wardrobe;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    const space = AppSpacing.sm;
    // In the mockup's order.
    const slots = [
      CharacterSlot.shirt,
      CharacterSlot.shorts,
      CharacterSlot.shoes,
      CharacterSlot.gloves,
      CharacterSlot.belt,
      CharacterSlot.background,
      CharacterSlot.frame,
      CharacterSlot.badge,
    ];
    return LayoutBuilder(
      builder: (context, box) {
        // Fewer per row rather than smaller text.
        final room = box.maxWidth / scale;
        final cols = room >= 350 ? 4 : (room >= 250 ? 3 : 2);
        final width = (box.maxWidth - space * (cols - 1)) / cols;
        // A shared minimum height, not IntrinsicHeight: stretched tiles
        // overflow on web when the Korean fallback font loads late.
        return Wrap(
          spacing: space,
          runSpacing: space,
          children: [
            for (final slot in slots)
              ConstrainedBox(
                constraints: BoxConstraints.tightFor(width: width)
                    .copyWith(minHeight: 132 * scale),
                child: _SlotTile(
                  slot,
                  wardrobe.equipped[slot],
                  // As CharacterFigure draws it: barefoot only in swimwear.
                  plain:
                      slot == CharacterSlot.shoes &&
                      (wardrobe.equipped[CharacterSlot.shirt] != null ||
                          wardrobe.equipped[CharacterSlot.shorts] != null),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile(this.slot, this.item, {required this.plain});

  final CharacterSlot slot;
  final CharacterItem? item;

  /// Whether something plain is worn here without an item.
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final name = slotName(l, slot);
    final worn = item;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: NeonFrame(
          key: ValueKey(slot),
          accent: AppColors.outline,
          radius: AppRadius.control,
          strokeWidth: 1,
          glow: false,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.control),
              onTap: () => showModalBottomSheet<void>(
                context: context,
                useRootNavigator: true,
                isScrollControlled: true,
                backgroundColor: AppColors.panel,
                builder: (_) => _SlotSheet(slot),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.md,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Dimmed while empty, so it does not look owned.
                    Opacity(
                      opacity: worn == null ? 0.3 : 1,
                      child: ItemArt(slot, item: worn),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    // A single long word shrinks a little instead of
                    // splitting.
                    if (name.contains(' '))
                      Text(
                        _keep(context, name),
                        textAlign: TextAlign.center,
                        style: t.labelLarge,
                      )
                    else
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(name, style: t.labelLarge),
                      ),
                    Text(
                      worn == null
                          ? plain
                                ? l.characterPlain
                                : l.characterEmpty
                          : _keep(context, itemName(l, worn.id)),
                      textAlign: TextAlign.center,
                      style: t.labelMedium?.copyWith(
                        color: worn == null
                            ? AppColors.textMuted
                            : AppColors.primary,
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

/// The owned items of one slot.
class _SlotSheet extends ConsumerWidget {
  const _SlotSheet(this.slot);

  final CharacterSlot slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final wardrobe = ref.watch(wardrobeProvider);
    final owned = [
      for (final i in characterCatalog)
        if (i.slot == slot && wardrobe.owned.contains(i.id)) i,
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              slotName(l, slot),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.md),
            if (owned.isEmpty) ...[
              Text(
                _keep(context, l.characterSlotNothing),
                style: const TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              NeonButton(
                icon: Icons.storefront,
                label: l.characterGoShop,
                onPressed: () {
                  ref
                      .read(characterTabProvider.notifier)
                      .select(CharacterTab.shop);
                  Navigator.pop(context);
                },
              ),
            ],
            for (final item in owned)
              _WearRow(
                item,
                worn: wardrobe.equipped[slot]?.id == item.id,
                after: () => Navigator.pop(context),
              ),
          ],
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow(
    this.item, {
    required this.detail,
    required this.action,
    super.key,
  });

  final CharacterItem item;
  final Widget detail;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: NeonFrame(
        accent: AppColors.outline,
        radius: AppRadius.control,
        strokeWidth: 1,
        glow: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: LayoutBuilder(
            builder: (context, box) {
              final text = Row(
                children: [
                  ItemArt(item.slot, item: item),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _keep(context, itemName(l, item.id)),
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        detail,
                      ],
                    ),
                  ),
                ],
              );
              // The button moves below rather than squeeze the text.
              final scale = MediaQuery.textScalerOf(context).scale(1);
              if (box.maxWidth / scale < 300) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    text,
                    const SizedBox(height: AppSpacing.sm),
                    action,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: text),
                  const SizedBox(width: AppSpacing.sm),
                  action,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// An owned item with its equip or unequip button.
class _WearRow extends ConsumerWidget {
  const _WearRow(this.item, {required this.worn, this.after});

  final CharacterItem item;
  final bool worn;
  final VoidCallback? after;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return _ItemRow(
      item,
      key: ValueKey('characterOwned_${item.id}'),
      detail: Text(
        worn ? l.equipped : slotName(l, item.slot),
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: worn ? AppColors.primary : AppColors.textMuted),
      ),
      action: NeonOutlinedButton(
        label: worn ? l.characterUnequip : l.equip,
        semanticLabel:
            '${worn ? l.characterUnequip : l.equip}: ${itemName(l, item.id)}',
        onPressed: () async {
          final shop = ref.read(shopServiceProvider);
          final messenger = ScaffoldMessenger.of(context);
          after?.call();
          try {
            await (worn ? shop.unequip(item.slot) : shop.equip(item));
          } on Object catch (e, stack) {
            reportFailure(e, stack, messenger, l.actionFailed);
          }
        },
      ),
    );
  }
}

class _OwnedList extends StatelessWidget {
  const _OwnedList(this.wardrobe);

  final Wardrobe wardrobe;

  @override
  Widget build(BuildContext context) {
    // Never empty: everyone owns the starter items.
    return Column(
      children: [
        for (final item in characterCatalog)
          if (wardrobe.owned.contains(item.id))
            _WearRow(item, worn: wardrobe.equipped[item.slot]?.id == item.id),
      ],
    );
  }
}

class _DailyBonus extends ConsumerWidget {
  const _DailyBonus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final left = adBonusesLeft(
      ref.watch(ledgerProvider).value ?? const [],
      ref.watch(todayProvider),
    );
    return AdRewardCard(
      key: const Key('dailyBonus'),
      title: l.adBonusTitle,
      body: l.adBonusBody(adBonusAmount, left, adBonusesPerDay),
      amount: left > 0 ? adBonusAmount : 0,
      claim: ref.read(adRewardServiceProvider).claimBonus,
    );
  }
}

class _ShopList extends ConsumerWidget {
  const _ShopList(this.wardrobe);

  final Wardrobe wardrobe;

  Future<void> _buy(
    BuildContext context,
    WidgetRef ref,
    CharacterItem item,
  ) async {
    if (ref.read(medalBalanceProvider) < item.price) {
      final enough = await context.push<bool>('/medal-history?item=${item.id}');
      if (!(enough ?? false) || !context.mounted) return;
    }
    final l = AppLocalizations.of(context);
    final shop = ref.read(shopServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    final name = itemName(l, item.id);
    final question = l.characterBuyBody(name, item.price);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.panel,
        scrollable: true,
        title: Text(l.characterBuyTitle),
        content: Text(_keep(context, question)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('characterBuyConfirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.characterBuy),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;
    try {
      await shop.buy(item);
      if (!context.mounted) return;
      final wear = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.panel,
          scrollable: true,
          icon: ItemArt(item.slot, item: item, size: 72),
          title: Text(l.characterBoughtTitle),
          content: Text(
            _keep(context, '$name\n${l.characterBoughtBody}'),
            textAlign: TextAlign.center,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.characterLater),
            ),
            FilledButton(
              key: const Key('characterWearNow'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.characterWearNow),
            ),
          ],
        ),
      );
      if (wear ?? false) await shop.equip(item);
    } on InsufficientMedals catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(l.characterNeedMore(e.price - e.balance))),
      );
    } on AlreadyOwned {
      // The list already dropped it.
    } on Object catch (e, stack) {
      reportFailure(e, stack, messenger, l.actionFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final balance = ref.watch(medalBalanceProvider);
    final forSale = [
      for (final item in characterCatalog)
        if (!wardrobe.owned.contains(item.id) &&
            (item.colorOf == null || wardrobe.owned.contains(item.colorOf)))
          item,
    ];
    if (forSale.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
        child: Text(
          _keep(context, l.characterShopSoldOut),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textMuted),
        ),
      );
    }
    final moreColors = characterCatalog.any(
      (i) => i.colorOf != null && !wardrobe.owned.contains(i.colorOf),
    );
    return Column(
      children: [
        if (moreColors)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
              _keep(context, l.characterColorsHint),
              style: t.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ),
        for (final item in forSale)
          _ItemRow(
            item,
            key: ValueKey('characterShop_${item.id}'),
            detail: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.stars,
                      size: 16,
                      color: AppColors.medalGold,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      '${item.price}',
                      semanticsLabel: '${item.price} ${l.medals}',
                      style: t.labelLarge?.copyWith(color: AppColors.medalGold),
                    ),
                  ],
                ),
                if (balance < item.price)
                  Text(
                    _keep(context, l.characterNeedMore(item.price - balance)),
                    style: t.labelMedium?.copyWith(color: AppColors.textMuted),
                  ),
              ],
            ),
            action: NeonOutlinedButton(
              label: l.characterBuy,
              semanticLabel: '${l.characterBuy}: ${itemName(l, item.id)}',
              onPressed: () => _buy(context, ref, item),
            ),
          ),
      ],
    );
  }
}
