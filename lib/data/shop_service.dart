import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/data/character_repository.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/character_catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:uuid/uuid.dart';

class AlreadyOwned implements Exception {
  const AlreadyOwned(this.itemId);

  final String itemId;

  @override
  String toString() => 'AlreadyOwned($itemId)';
}

class NotOwned implements Exception {
  const NotOwned(this.itemId);

  final String itemId;

  @override
  String toString() => 'NotOwned($itemId)';
}

/// The ownership and price rules around [CharacterRepository].
class ShopService {
  ShopService(this._db, this._characters, this._ledger, this._clock);

  final AppDatabase _db;
  final CharacterRepository _characters;
  final LedgerRepository _ledger;
  final DateTime Function() _clock;

  /// Pays and owns, or neither. Throws [AlreadyOwned] or
  /// [InsufficientMedals].
  Future<void> buy(CharacterItem item) => _db.transaction(() async {
    if (await _owns(item.id)) throw AlreadyOwned(item.id);
    final entry = purchase(
      item,
      await _ledger.load(),
      const Uuid().v4,
      _clock().toUtc(),
    );
    await _ledger.append([entry]);
    await _characters.own(item.id);
  });

  /// Throws [NotOwned].
  Future<void> equip(CharacterItem item) => _db.transaction(() async {
    if (!await _owns(item.id)) throw NotOwned(item.id);
    await _characters.equip(item.slot, item.id);
  });

  /// Stores an empty id, so that a starter item stays taken off: a slot
  /// without any row wears its starter.
  Future<void> unequip(CharacterSlot slot) => _characters.equip(slot, '');

  Future<bool> _owns(String itemId) async {
    if (starterItemIds.contains(itemId)) return true;
    final query = _db.select(_db.characterItems)
      ..where((t) => t.itemId.equals(itemId) & t.deletedAt.isNull());
    return await query.getSingleOrNull() != null;
  }
}

final shopServiceProvider = Provider<ShopService>(
  (ref) => ShopService(
    ref.watch(databaseProvider),
    ref.watch(characterRepositoryProvider),
    ref.watch(ledgerRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

/// What the user owns and wears, starter items included.
typedef Wardrobe = ({
  Set<String> owned,
  Map<CharacterSlot, CharacterItem> equipped,
});

final wardrobeProvider = Provider<Wardrobe>((ref) {
  final character = ref.watch(userCharacterProvider).value;
  final equipped = <CharacterSlot, CharacterItem>{};
  for (final slot in CharacterSlot.values) {
    final id =
        character?.equipped[slot] ??
        starterItemIds.where((s) => catalogItem(s)!.slot == slot).firstOrNull;
    final item = catalogItem(id);
    if (item != null) equipped[slot] = item;
  }
  return (
    owned: {...starterItemIds, ...?character?.ownedItemIds},
    equipped: equipped,
  );
});
