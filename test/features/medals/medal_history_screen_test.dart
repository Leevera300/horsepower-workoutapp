import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/domain/character_catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:horsepower/features/medals/medal_history_screen.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/test_database.dart';
import '../screen_harness.dart';

MedalTransaction _entry(
  int day,
  MedalReason reason,
  int amount, [
  Map<String, Object?> params = const {},
]) => MedalTransaction(
  id: '$day',
  amount: amount,
  reason: reason,
  createdAt: DateTime.utc(2026, 12, day, 12),
  params: params,
);

void main() {
  for (final lang in ['en', 'ko']) {
    testWidgets('lists the ledger newest first, $lang', (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 3000 * 3);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final db = memoryDatabase();
      addTearDown(db.close);
      final reasons = [
        for (final r in MedalReason.values)
          if (r != MedalReason.shopPurchase && r != MedalReason.reversal) r,
      ];
      await LedgerRepository(db).append([
        for (final (i, r) in reasons.indexed) _entry(i + 1, r, 200),
        _entry(20, MedalReason.shopPurchase, -120, {'itemId': 'shoes_gold'}),
        _entry(21, MedalReason.reversal, -20, {'reason': 'workoutLogged'}),
      ]);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: appTheme,
            locale: Locale(lang),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const MedalHistoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('2,060'), findsOneWidget);
      expect(find.text('-120'), findsOneWidget);
      expect(find.text('+200'), findsNWidgets(11));
      if (lang == 'en') {
        expect(find.text('Unlocked Gold Sprint Shoes'), findsOneWidget);
        expect(find.text('Correction: Log a workout'), findsOneWidget);
        expect(find.text('7-day streak'), findsOneWidget);
        expect(find.text('Dec 21, 2026'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('-20')).dy,
          lessThan(tester.getTopLeft(find.text('-120')).dy),
        );
      }
    });
  }

  for (final (lang, scale, width) in layouts) {
    testWidgets('fits $lang x$scale at $width', (tester) async {
      await pumpScreen(
        tester,
        MedalHistoryScreen(item: catalogItem('shirt_iron_gold')),
        lang: lang,
        scale: scale,
        width: width,
      );
      await scrollThrough(tester);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('empty state', (tester) async {
    final db = memoryDatabase();
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: appTheme,
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const MedalHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('No medals yet'), findsOneWidget);
    // The total, free and bought.
    expect(find.text('0'), findsNWidgets(3));
  });
}
