import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/domain/character.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:uuid/uuid.dart';

/// Owned and equipped items. Price and ownership rules belong to the caller.
class CharacterRepository {
  CharacterRepository(this._db);

  /// The app has one character.
  static const id = 'local';

  final AppDatabase _db;

  Stream<UserCharacter> watch() {
    // A custom query only to follow both tables with one stream.
    final changes = _db.customSelect(
      'SELECT 1',
      readsFrom: {_db.characterItems, _db.userCharacterSlots},
    );
    return changes.watch().asyncMap((_) => _load());
  }

  Future<UserCharacter> _load() async {
    final owned =
        await (_db.select(_db.characterItems)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.rowId)]))
            .get();
    final equipped = await (_db.select(
      _db.userCharacterSlots,
    )..where((t) => t.deletedAt.isNull())).get();
    return UserCharacter(
      id: id,
      ownedItemIds: [for (final r in owned) r.itemId],
      equipped: {for (final r in equipped) r.slot: r.itemId},
    );
  }

  Future<void> own(String itemId) {
    final now = DateTime.now().toUtc();
    return _db
        .into(_db.characterItems)
        .insert(
          CharacterItemsCompanion.insert(
            id: const Uuid().v4(),
            itemId: itemId,
            updatedAt: now,
          ),
          onConflict: DoUpdate(
            (_) => CharacterItemsCompanion(
              updatedAt: Value(now),
              deletedAt: const Value(null),
            ),
            target: [_db.characterItems.itemId],
          ),
        );
  }

  Future<void> equip(CharacterSlot slot, String itemId) {
    final now = DateTime.now().toUtc();
    return _db
        .into(_db.userCharacterSlots)
        .insert(
          UserCharacterSlotsCompanion.insert(
            id: const Uuid().v4(),
            slot: slot,
            itemId: itemId,
            updatedAt: now,
          ),
          onConflict: DoUpdate(
            (_) => UserCharacterSlotsCompanion(
              itemId: Value(itemId),
              updatedAt: Value(now),
              deletedAt: const Value(null),
            ),
            target: [_db.userCharacterSlots.slot],
          ),
        );
  }

  Future<void> unequip(CharacterSlot slot) {
    final now = DateTime.now().toUtc();
    return (_db.update(
      _db.userCharacterSlots,
    )..where((t) => t.slot.equalsValue(slot))).write(
      UserCharacterSlotsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }
}

final characterRepositoryProvider = Provider<CharacterRepository>(
  (ref) => CharacterRepository(ref.watch(databaseProvider)),
);

final userCharacterProvider = StreamProvider<UserCharacter>(
  (ref) => ref.watch(characterRepositoryProvider).watch(),
);
