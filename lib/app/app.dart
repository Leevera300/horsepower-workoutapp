import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class HorsePowerApp extends ConsumerWidget {
  const HorsePowerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (c) => AppLocalizations.of(c).appName,
      theme: appTheme,
      locale: ref.watch(localeProvider),
      // Not AppLocalizations.localizationsDelegates: it uses the legacy
      // flutter/material delegate, not material_ui's.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
