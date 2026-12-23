import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/ai_coach/ai_coach_screen.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../prefs.dart';

Future<void> _pump(
  WidgetTester tester,
  Set<MuscleGroup> trained, {
  String lang = 'en',
  double scale = 1,
}) async {
  tester.view.physicalSize = const Size(360 * 3, 1600 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        trainedThisWeekProvider.overrideWithValue(trained),
        await prefsOverride(),
      ],
      child: MaterialApp(
        theme: appTheme,
        locale: Locale(lang),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: c!,
        ),
        home: const AiCoachScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('chest and arms only suggests a lower-body day', (tester) async {
    await _pump(tester, {
      MuscleGroup.chest,
      MuscleGroup.biceps,
      MuscleGroup.triceps,
    });
    for (final t in [
      'AI Coach Preview',
      'Test version: fixed rules, not AI yet',
      'Lower Body Day',
      'Squat',
      'Romanian Deadlift',
      'Back',
      'Quads',
      'Start this workout',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('Chest'), findsNothing);
  });

  for (final lang in ['en', 'ko']) {
    testWidgets('empty and complete weeks fit, $lang', (tester) async {
      await _pump(tester, {}, lang: lang, scale: 1.3);
      expect(tester.takeException(), isNull);
      await _pump(tester, MuscleGroup.values.toSet(), lang: lang, scale: 1.3);
      expect(tester.takeException(), isNull);
    });
  }
}
