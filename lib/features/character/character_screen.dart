import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/character/sample_character_data.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/features/home/sample_home_data.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/asset_slot.dart';
import 'package:horsepower/shared/division_badge.dart';
import 'package:horsepower/shared/medal_balance_pill.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
import 'package:horsepower/shared/slot_name.dart';
import 'package:material_ui/material_ui.dart';

enum CharacterTab { appearance, owned, shop }

const _gap = 10.0;

class CharacterScreen extends ConsumerStatefulWidget {
  const CharacterScreen({super.key});

  @override
  ConsumerState<CharacterScreen> createState() => _CharacterScreenState();
}

class _CharacterScreenState extends ConsumerState<CharacterScreen> {
  CharacterTab _tab = CharacterTab.appearance;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final data = ref.watch(characterDataProvider);
    final home = ref.watch(homeDataProvider);
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    const gap = SizedBox(height: _gap);
    return ColoredBox(
      key: const Key('character'),
      color: AppColors.bg,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, AppSpacing.sm, 12, _gap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(medals: home.medals),
              gap,
              SegmentedTabs<CharacterTab>(
                options: [
                  (CharacterTab.appearance, l.characterAppearance),
                  (CharacterTab.owned, l.owned),
                  (CharacterTab.shop, l.characterShop),
                ],
                selected: _tab,
                onChanged: (t) => setState(() => _tab = t),
              ),
              gap,
              const _Stage(),
              gap,
              _NameCard(name: ko ? data.name.ko : data.name.en, home: home),
              gap,
              if (_tab == CharacterTab.appearance)
                _ItemGrid(items: data.items)
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                  child: Text(
                    ko ? keepAll(l.characterComingSoon) : l.characterComingSoon,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
              gap,
              NeonButton(
                icon: Icons.history,
                label: l.transactionHistory,
                onPressed: () {}, // the history screen is #22
              ),
            ],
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
        MedalBalancePill(balance: medals),
      ],
    );
  }
}

/// The character in the gym. The background art already carries the neon
/// horse sign and the hexagon platform, so neither is drawn again here.
class _Stage extends StatelessWidget {
  const _Stage();

  static const _height = 300.0;

  // Wider than this, the cover-cropped art no longer lines up with the feet.
  static const _maxWidth = 400.0;

  static const _characterHeight = 222.0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: LayoutBuilder(
        builder: (context, box) {
          final width = math.min(box.maxWidth, _maxWidth);
          return NeonFrame(
            glowAlpha: 0.22,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.panel),
              child: SizedBox(
                width: width,
                height: _height,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    AssetSlot(
                      AssetSlotName.heroBackground,
                      width: width,
                      height: _height,
                    ),
                    // Puts the feet on the platform in the background art.
                    const Positioned(
                      bottom: 27,
                      child: AssetSlot(
                        AssetSlotName.character,
                        width: _characterHeight * 2 / 3,
                        height: _characterHeight,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NameCard extends StatelessWidget {
  const _NameCard({required this.name, required this.home});

  final String name;
  final HomeData home;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final div = home.division;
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
                  onPressed: () {},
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

class _ItemGrid extends StatelessWidget {
  const _ItemGrid({required this.items});

  final List<SlotItem> items;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    const space = AppSpacing.sm;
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
            for (final item in items)
              ConstrainedBox(
                constraints: BoxConstraints.tightFor(width: width)
                    .copyWith(minHeight: 132 * scale),
                child: _ItemTile(item),
              ),
          ],
        );
      },
    );
  }
}

// Placeholders until the item artwork exists.
IconData _icon(SlotItem item) => item.state == ItemState.locked
    ? Icons.lock_outline
    : switch (item.slot) {
        CharacterSlot.shirt => Icons.checkroom,
        CharacterSlot.shorts => Icons.dry_cleaning,
        CharacterSlot.shoes => Icons.directions_run,
        CharacterSlot.gloves => Icons.sports_mma,
        CharacterSlot.belt => Icons.linear_scale,
        CharacterSlot.background => Icons.landscape,
        CharacterSlot.frame => Icons.crop_square,
        CharacterSlot.badge => Icons.shield_outlined,
      };

class _ItemTile extends StatelessWidget {
  const _ItemTile(this.item);

  final SlotItem item;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    final name = slotName(l, item.slot);
    final (state, color) = switch (item.state) {
      ItemState.equipped => (l.equipped, AppColors.primary),
      ItemState.owned => (l.owned, AppColors.primary.withValues(alpha: 0.7)),
      ItemState.locked => (l.locked, AppColors.textMuted),
    };
    final price = item.price;
    return MergeSemantics(
      child: NeonFrame(
        key: ValueKey(item.slot),
        accent: AppColors.outline,
        radius: AppRadius.control,
        strokeWidth: 1,
        glow: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.md,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _icon(item),
                size: 36,
                color: item.state == ItemState.locked
                    ? AppColors.textMuted
                    : AppColors.text,
              ),
              const SizedBox(height: AppSpacing.sm),
              // A single long word shrinks a little instead of splitting.
              if (name.contains(' '))
                Text(
                  ko ? keepAll(name) : name,
                  textAlign: TextAlign.center,
                  style: t.labelLarge,
                )
              else
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(name, style: t.labelLarge),
                ),
              Text(
                state,
                textAlign: TextAlign.center,
                style: t.labelMedium?.copyWith(color: color),
              ),
              if (price != null)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.stars,
                        size: 16,
                        color: AppColors.medalGold,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        '$price',
                        semanticsLabel: '$price ${l.medals}',
                        style: t.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
