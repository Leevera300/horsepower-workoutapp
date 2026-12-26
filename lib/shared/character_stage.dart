import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/preferences.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/asset_slot.dart';
import 'package:horsepower/shared/item_art.dart';
import 'package:horsepower/shared/item_name.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:material_ui/material_ui.dart';

/// Tints over the gym art until the backgrounds have their own.
const Map<String, List<Color>> _backgroundTints = {
  'bg_arena': [Color(0xB3FF2D6F), Color(0x664A00B0)],
  'bg_sunset': [Color(0xB3FF8A2D), Color(0x66B0004A)],
};

const Map<String, Color> _frameColors = {
  'frame_neon': AppColors.musclePrimary,
  'frame_gold': AppColors.medalGold,
};

/// Bottom to top: gloves over sleeves, belt over shirt and shorts.
const List<CharacterSlot> _layers = [
  CharacterSlot.shoes,
  CharacterSlot.shorts,
  CharacterSlot.shirt,
  CharacterSlot.belt,
  CharacterSlot.gloves,
];

const Set<CharacterSlot> _clothes = {
  CharacterSlot.shoes,
  CharacterSlot.shorts,
  CharacterSlot.shirt,
};

/// The character in what it wears: a body in black swimwear, the outlines that
/// hide it under each worn garment, and one picture per worn item on top, `assets/images/character/<figure>/<item id>.png`
/// (made by tool/make_character_layers.py).
class CharacterFigure extends ConsumerWidget {
  const CharacterFigure(
    this.equipped, {
    required this.height,
    this.figure,
    super.key,
  });

  final Map<CharacterSlot, CharacterItem> equipped;
  final double height;

  /// Whose body; null is the user's own.
  final Figure? figure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final worn = [for (final slot in _layers) ?equipped[slot]];
    final under = [
      // Plain shoes with any clothes; barefoot only in swimwear.
      if (worn.any((i) => _clothes.contains(i.slot))) CharacterSlot.shoes,
      for (final slot in const [
        CharacterSlot.shorts,
        CharacterSlot.shirt,
        CharacterSlot.gloves,
      ])
        if (equipped[slot] != null) slot,
    ];
    final body = figure ?? ref.watch<Figure>(figureProvider);
    final folder = 'assets/images/character/${body.name}';
    Widget layer(String name, {Key? key}) => Image.asset(
      '$folder/$name.png',
      key: key,
      width: height * 2 / 3,
      height: height,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
    return Semantics(
      image: true,
      label: [
        l.character,
        for (final item in worn) itemName(l, item.id),
      ].join(', '),
      child: ExcludeSemantics(
        child: SizedBox(
          width: height * 2 / 3,
          height: height,
          child: Stack(
            children: [
              layer('base'),
              for (final slot in under)
                layer(
                  'under_${slot.name}',
                  key: ValueKey('characterUnder_${slot.name}'),
                ),
              for (final item in worn)
                inItemColor(
                  item,
                  layer(
                    item.colorOf ?? item.id,
                    key: ValueKey('characterWorn_${item.id}'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The character in the gym with what it wears. The background art already
/// carries the neon horse sign and the hexagon platform, so neither is drawn
/// again here.
class CharacterStage extends StatelessWidget {
  const CharacterStage(
    this.equipped, {
    required this.width,
    required this.height,
    required this.characterHeight,
    required this.feet,
    required this.badgeSize,
    this.alwaysFramed = true,
    this.figure,
    super.key,
  });

  final Map<CharacterSlot, CharacterItem> equipped;
  final double width;
  final double height;
  final double characterHeight;

  /// Space under the character's feet.
  final double feet;
  final double badgeSize;

  /// Draws a plain outline when no frame is equipped.
  final bool alwaysFramed;

  /// See [CharacterFigure.figure].
  final Figure? figure;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tint = _backgroundTints[equipped[CharacterSlot.background]?.id];
    final frame = _frameColors[equipped[CharacterSlot.frame]?.id];
    final badge = equipped[CharacterSlot.badge];
    final inset = badgeSize < 48 ? AppSpacing.xs : AppSpacing.md;
    final art = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.panel),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            AssetSlot(
              AssetSlotName.heroBackground,
              width: width,
              height: height,
            ),
            if (tint != null)
              Positioned.fill(
                child: DecoratedBox(
                  key: const Key('characterBackground'),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: tint,
                    ),
                  ),
                ),
              ),
            Positioned(
              bottom: feet,
              child: CharacterFigure(
                equipped,
                height: characterHeight,
                figure: figure,
              ),
            ),
            if (badge != null)
              Positioned(
                top: inset,
                left: inset,
                child: _Chip(
                  badge,
                  size: badgeSize,
                  color: AppColors.medalGold,
                  label: itemName(l, badge.id),
                ),
              ),
          ],
        ),
      ),
    );
    if (frame == null && !alwaysFramed) return art;
    return NeonFrame(
      accent: frame,
      strokeWidth: frame == null ? 1.5 : 5,
      glowAlpha: frame == null ? 0.22 : 0.45,
      child: art,
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(
    this.item, {
    required this.size,
    required this.color,
    required this.label,
  });

  final CharacterItem item;
  final double size;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Container(
        key: ValueKey('characterWorn_${item.id}'),
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.bg.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(color: color),
          boxShadow: neonGlow(color, alpha: 0.2),
        ),
        child: ItemArt(item.slot, item: item, size: size * 0.6, color: color),
      ),
    );
  }
}
