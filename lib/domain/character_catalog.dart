import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/enums.dart';

/// Every item there is. Cosmetic only: nothing here touches stats or rankings.
final List<CharacterItem> characterCatalog = [
  ..._items,
  for (final id in _colored)
    for (final color in ItemColor.values)
      if (!_lookAlikes.contains((id, color)))
        CharacterItem(
          id: '${id}_${color.name}',
          slot: _items.firstWhere((i) => i.id == id).slot,
          price: _colorPrices[color]!,
          colorOf: id,
          color: color,
        ),
];

const List<CharacterItem> _items = [
  CharacterItem(id: 'shirt_iron', slot: CharacterSlot.shirt, price: 80),
  CharacterItem(id: 'shirt_neon', slot: CharacterSlot.shirt, price: 160),
  CharacterItem(id: 'shorts_black', slot: CharacterSlot.shorts, price: 70),
  CharacterItem(id: 'shorts_violet', slot: CharacterSlot.shorts, price: 140),
  CharacterItem(id: 'shoes_gold', slot: CharacterSlot.shoes, price: 120),
  CharacterItem(id: 'shoes_neon', slot: CharacterSlot.shoes, price: 220),
  CharacterItem(id: 'gloves_power', slot: CharacterSlot.gloves, price: 100),
  CharacterItem(id: 'belt_elite', slot: CharacterSlot.belt, price: 150),
  CharacterItem(id: 'bg_arena', slot: CharacterSlot.background, price: 180),
  CharacterItem(id: 'bg_sunset', slot: CharacterSlot.background, price: 260),
  CharacterItem(id: 'badge_founder', slot: CharacterSlot.badge, price: 200),
  CharacterItem(id: 'frame_neon', slot: CharacterSlot.frame, price: 150),
  CharacterItem(id: 'frame_gold', slot: CharacterSlot.frame, price: 300),
];

/// One of each kind: in one colour, the other looks almost the same.
const _colored = [
  'shirt_iron',
  'shorts_violet',
  'shoes_neon',
  'gloves_power',
  'belt_elite',
];

/// Colours another item already has.
const Set<(String, ItemColor)> _lookAlikes = {
  ('gloves_power', ItemColor.crimson),
  ('belt_elite', ItemColor.gold),
  ('shoes_neon', ItemColor.gold),
};

/// Together about a year of regular training, so that medals keep their use.
const Map<ItemColor, int> _colorPrices = {
  ItemColor.crimson: 300,
  ItemColor.ocean: 450,
  ItemColor.emerald: 600,
  ItemColor.rose: 800,
  ItemColor.gold: 1200,
};

/// Owned by everyone, and worn until the user chooses otherwise.
const Set<String> starterItemIds = {'shirt_iron', 'shorts_black'};

CharacterItem? catalogItem(String? id) =>
    characterCatalog.where((i) => i.id == id).firstOrNull;
