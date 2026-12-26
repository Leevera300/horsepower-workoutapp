import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:horsepower/domain/enums.dart';

part 'character.freezed.dart';
part 'character.g.dart';

@freezed
abstract class CharacterItem with _$CharacterItem {
  const factory CharacterItem({
    required String id,
    required CharacterSlot slot,
    required int price,

    /// Another item's picture, drawn in [color].
    String? colorOf,
    ItemColor? color,
  }) = _CharacterItem;

  factory CharacterItem.fromJson(Map<String, dynamic> json) =>
      _$CharacterItemFromJson(json);
}

@freezed
abstract class UserCharacter with _$UserCharacter {
  const factory UserCharacter({
    required String id,
    @Default(<CharacterSlot, String>{}) Map<CharacterSlot, String> equipped,
    @Default(<String>[]) List<String> ownedItemIds,
  }) = _UserCharacter;

  factory UserCharacter.fromJson(Map<String, dynamic> json) =>
      _$UserCharacterFromJson(json);
}
