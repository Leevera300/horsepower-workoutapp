import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/l10n/app_localizations.dart';

String slotName(AppLocalizations l, CharacterSlot s) => switch (s) {
  CharacterSlot.shirt => l.characterSlotShirt,
  CharacterSlot.shorts => l.characterSlotShorts,
  CharacterSlot.shoes => l.characterSlotShoes,
  CharacterSlot.gloves => l.characterSlotGloves,
  CharacterSlot.belt => l.characterSlotBelt,
  CharacterSlot.background => l.characterSlotBackground,
  CharacterSlot.badge => l.characterSlotBadge,
  CharacterSlot.frame => l.characterSlotFrame,
};
