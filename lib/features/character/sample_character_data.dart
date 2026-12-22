import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/home/sample_home_data.dart';

enum ItemState { equipped, owned, locked }

typedef SlotItem = ({CharacterSlot slot, ItemState state, int? price});

/// What the Character screen shows besides the medal balance and division,
/// which come from [homeDataProvider].
class CharacterData {
  const CharacterData({required this.name, required this.items});

  final Bilingual name;

  /// In grid order.
  final List<SlotItem> items;
}

/// Sample data; a repository replaces this later.
final characterDataProvider = Provider<CharacterData>(
  (ref) => const CharacterData(
    name: (en: 'Horsepower', ko: '마력'),
    items: [
      (slot: CharacterSlot.shirt, state: ItemState.equipped, price: null),
      (slot: CharacterSlot.shorts, state: ItemState.equipped, price: null),
      (slot: CharacterSlot.shoes, state: ItemState.equipped, price: null),
      (slot: CharacterSlot.gloves, state: ItemState.owned, price: null),
      (slot: CharacterSlot.belt, state: ItemState.owned, price: null),
      (slot: CharacterSlot.background, state: ItemState.equipped, price: null),
      (slot: CharacterSlot.frame, state: ItemState.equipped, price: null),
      (slot: CharacterSlot.badge, state: ItemState.locked, price: 500),
    ],
  ),
);
