import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/shared/units.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Choices about this device's app, kept in shared_preferences like the
// language.

/// Which body the character has.
enum Figure { male, female }

/// The bodies there are pictures for, in
/// `assets/images/character/<figure>/`. The female one waits for its artwork.
const List<Figure> availableFigures = [Figure.male];

Figure figureOf(Gender? gender) =>
    gender == Gender.female && availableFigures.contains(Figure.female)
    ? Figure.female
    : Figure.male;

final figureProvider = NotifierProvider<FigureNotifier, Figure>(
  FigureNotifier.new,
);

class FigureNotifier extends Notifier<Figure> {
  static const _key = 'figure';

  @override
  Figure build() {
    final saved = Figure.values
        .asNameMap()[ref.read(sharedPreferencesProvider).getString(_key)];
    if (saved != null && availableFigures.contains(saved)) return saved;
    // Follows the profile until the user picks one.
    final gender =
        (ref.watch(profileProvider).value ?? ref.watch(initialProfileProvider))
            ?.gender;
    return figureOf(gender);
  }

  Future<void> set(Figure figure) async {
    state = figure;
    await ref.read(sharedPreferencesProvider).setString(_key, figure.name);
  }
}

final unitsProvider = NotifierProvider<UnitsNotifier, Units>(UnitsNotifier.new);

class UnitsNotifier extends Notifier<Units> {
  static const _key = 'units';

  @override
  Units build() =>
      Units.values.asNameMap()[ref
          .read(sharedPreferencesProvider)
          .getString(_key)] ??
      Units.metric;

  Future<void> set(Units units) async {
    state = units;
    await ref.read(sharedPreferencesProvider).setString(_key, units.name);
  }
}

/// The unfinished workout on the Log tab, as JSON, so that it survives a
/// restart; null when there is none.
final draftStoreProvider = Provider<DraftStore>(
  (ref) => DraftStore(ref.watch(sharedPreferencesProvider)),
);

class DraftStore {
  DraftStore(this._prefs);

  static const _key = 'logDraft';
  final SharedPreferences _prefs;

  String? read() => _prefs.getString(_key);

  Future<void> write(String? json) =>
      json == null ? _prefs.remove(_key) : _prefs.setString(_key, json);
}
