import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/app.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/features/ads/admob_ads.dart';
import 'package:horsepower/features/ads/ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The screens are laid out for an upright phone.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase();
  // Loaded up front so a returning user never sees Welcome flash by.
  final profile = await ProfileRepository(db).load();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        initialProfileProvider.overrideWithValue(profile),
        if (!kIsWeb) adsProvider.overrideWithValue(AdMobAds()),
      ],
      child: const HorsePowerApp(),
    ),
  );
}
