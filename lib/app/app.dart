import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/preferences.dart';
import 'package:horsepower/app/router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/units.dart';
import 'package:material_ui/material_ui.dart';

class HorsePowerApp extends ConsumerStatefulWidget {
  const HorsePowerApp({super.key});

  @override
  ConsumerState<HorsePowerApp> createState() => _HorsePowerAppState();
}

class _HorsePowerAppState extends ConsumerState<HorsePowerApp> {
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    // "Today" moves on while the app sleeps, when timers do not run.
    _lifecycle = AppLifecycleListener(onResume: _rollOver);
    _schedule();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _rollOver() {
    refreshToday(ref);
    _schedule();
  }

  /// One timer, for the next local midnight.
  void _schedule() {
    final now = ref.read(clockProvider)().toLocal();
    _midnight?.cancel();
    _midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      _rollOver,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (c) => AppLocalizations.of(c).appName,
      theme: appTheme,
      locale: ref.watch(localeProvider),
      // Not AppLocalizations.localizationsDelegates: it uses the legacy
      // flutter/material delegate, not material_ui's.
      localizationsDelegates: [
        UnitsLocalizationsDelegate(ref.watch(unitsProvider)),
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
