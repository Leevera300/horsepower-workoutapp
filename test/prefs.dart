import 'package:flutter_riverpod/misc.dart';
import 'package:horsepower/app/locale.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Empty settings, or [values], in memory.
Future<Override> prefsOverride([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return sharedPreferencesProvider.overrideWithValue(
    await SharedPreferences.getInstance(),
  );
}
