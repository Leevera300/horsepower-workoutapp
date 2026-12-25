import 'package:horsepower/domain/character_catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/slot_name.dart';

/// Translated catalog item name; an unknown id is returned as is.
String itemName(AppLocalizations l, String id) {
  final item = catalogItem(id);
  final color = switch (item?.color) {
    null => null,
    ItemColor.crimson => l.itemColorCrimson,
    ItemColor.ocean => l.itemColorOcean,
    ItemColor.emerald => l.itemColorEmerald,
    ItemColor.violet => l.itemColorViolet,
    ItemColor.gold => l.itemColorGold,
  };
  return color == null
      ? _name(l, id)
      : l.itemInColor(color, slotName(l, item!.slot));
}

String _name(AppLocalizations l, String id) => switch (id) {
  'shirt_iron' => l.itemIronShirt,
  'shirt_neon' => l.characterItemNeonShirt,
  'shorts_black' => l.itemBlackShorts,
  'shorts_violet' => l.characterItemVioletShorts,
  'shoes_gold' => l.itemGoldSprintShoes,
  'shoes_neon' => l.characterItemNeonShoes,
  'gloves_power' => l.itemPowerGloves,
  'belt_elite' => l.itemEliteBelt,
  'bg_arena' => l.itemArenaBackground,
  'bg_sunset' => l.characterItemSunsetBackground,
  'badge_founder' => l.itemFounderBadge,
  'frame_neon' => l.characterItemNeonFrame,
  'frame_gold' => l.characterItemGoldFrame,
  _ => id,
};
