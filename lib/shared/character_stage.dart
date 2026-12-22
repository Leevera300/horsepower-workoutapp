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

/// Worn as chips beside the character until there are sprites.
const List<CharacterSlot> _clothes = [
  CharacterSlot.shirt,
  CharacterSlot.shorts,
  CharacterSlot.shoes,
  CharacterSlot.gloves,
  CharacterSlot.belt,
];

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
    this.clothes = false,
    this.alwaysFramed = true,
    super.key,
  });

  final Map<CharacterSlot, CharacterItem> equipped;
  final double width;
  final double height;
  final double characterHeight;

  /// Space under the character's feet.
  final double feet;
  final double badgeSize;

  /// Also shows the worn clothes, as chips.
  final bool clothes;

  /// Draws a plain outline when no frame is equipped.
  final bool alwaysFramed;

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
              child: AssetSlot(
                AssetSlotName.character,
                width: characterHeight * 2 / 3,
                height: characterHeight,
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
            if (clothes)
              Positioned(
                top: inset,
                right: inset,
                child: Column(
                  children: [
                    for (final slot in _clothes)
                      if (equipped[slot] case final item?)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _Chip(
                            item,
                            size: 40,
                            color: AppColors.primary,
                            label: itemName(l, item.id),
                          ),
                        ),
                  ],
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
        child: ItemArt(item.slot, size: size * 0.6, color: color),
      ),
    );
  }
}
