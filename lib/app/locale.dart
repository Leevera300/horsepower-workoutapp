import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _localeKey = 'locale';

/// Overridden in main() once SharedPreferences has loaded.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(),
);

/// null means follow the device locale.
final localeProvider = NotifierProvider<LocaleNotifier, Locale?>(
  LocaleNotifier.new,
);

class LocaleNotifier extends Notifier<Locale?> {
  @override
  Locale? build() {
    final code = ref.read(sharedPreferencesProvider).getString(_localeKey);
    return code == null ? null : Locale(code);
  }

  // Stays in shared_preferences: the database has no settings table.
  Future<void> set(Locale l) async {
    state = l;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_localeKey, l.languageCode);
  }
}
