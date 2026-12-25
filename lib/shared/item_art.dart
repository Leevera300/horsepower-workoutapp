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

/// [child], a picture of [item], in the item's colour.
Widget inItemColor(CharacterItem? item, Widget child) {
  final color = switch (item?.color) {
    null => null,
    ItemColor.crimson => const Color(0xFFFF3C50),
    ItemColor.ocean => const Color(0xFF3C8CFF),
    ItemColor.emerald => const Color(0xFF32DC82),
    ItemColor.violet => const Color(0xFFC85AFF),
    ItemColor.gold => const Color(0xFFFFBE28),
  };
  if (color == null) return child;
  // The brightness of the picture times the colour, lifted because most of the
  // pictures are dark.
  List<double> row(double c) => [
    for (final share in const [0.299, 0.587, 0.114]) share * c * 1.8,
    0,
    0,
  ];
  return ColorFiltered(
    colorFilter: ColorFilter.matrix([
      ...row(color.r),
      ...row(color.g),
      ...row(color.b),
      ...const [0, 0, 0, 1, 0],
    ]),
    child: child,
  );
}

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
      child: inItemColor(
        item,
        Image.asset(
          'assets/images/items/${item?.colorOf ?? item?.id ?? slot.name}.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) =>
              Icon(slotIcon(slot), size: size, color: color ?? AppColors.text),
        ),
      ),
    );
  }
}
