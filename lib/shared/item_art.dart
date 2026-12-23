import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:material_ui/material_ui.dart';

IconData slotIcon(CharacterSlot slot) => switch (slot) {
  CharacterSlot.shirt => Icons.checkroom,
  CharacterSlot.shorts => Icons.dry_cleaning,
  CharacterSlot.shoes => Icons.directions_run,
  CharacterSlot.gloves => Icons.sports_mma,
  CharacterSlot.belt => Icons.linear_scale,
  CharacterSlot.background => Icons.landscape,
  CharacterSlot.badge => Icons.military_tech,
  CharacterSlot.frame => Icons.filter_frames,
};

/// Artwork of an [item], `assets/images/items/<item id>.png`, or without one
/// the slot's own, `<slot>.png`; an icon while the file is missing.
class ItemArt extends StatelessWidget {
  const ItemArt(this.slot, {this.item, this.size = 36, this.color, super.key});

  final CharacterSlot slot;
  final CharacterItem? item;
  final double size;

  /// Colour of the fallback icon.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Image.asset(
        'assets/images/items/${item?.id ?? slot.name}.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) =>
            Icon(slotIcon(slot), size: size, color: color ?? AppColors.text),
      ),
    );
  }
}
