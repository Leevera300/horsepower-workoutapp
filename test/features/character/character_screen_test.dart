import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/features/character/character_screen.dart';
import 'package:horsepower/features/character/sample_character_data.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester, {
  String lang = 'en',
  double scale = 1,
  double width = 390,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = Size(width * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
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
        home: const Scaffold(body: CharacterScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Tiles sharing the first tile's row.
int _perRow(WidgetTester tester) {
  double top(CharacterSlot s) => tester.getTopLeft(find.byKey(ValueKey(s))).dy;
  return CharacterSlot.values
      .where((s) => top(s) == top(CharacterSlot.shirt))
      .length;
}

void main() {
  for (final lang in ['en', 'ko']) {
    for (final scale in [1.0, 1.3]) {
      for (final width in [360.0, 390.0]) {
        testWidgets('no overflow $lang x$scale ${width}pt', (tester) async {
          await _pump(tester, lang: lang, scale: scale, width: width);
          expect(tester.takeException(), isNull);
          expect(_perRow(tester), width == 390 && scale == 1 ? 4 : 3);
        });
      }
    }
  }

  testWidgets('English sections', (tester) async {
    await _pump(tester);
    for (final t in [
      'Character',
      '1,240',
      'Appearance',
      'Shop',
      'Horsepower',
      'Gold Division',
      'Shirt',
      'Shorts',
      'Shoes',
      'Gloves',
      'Belt',
      'Background',
      'Profile Frame',
      'Badge',
      'Locked',
      '500',
      'Medal history',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('Equipped'), findsNWidgets(5));
    // Two tiles and the tab.
    expect(find.text('Owned'), findsNWidgets(3));
    expect(find.byTooltip('Edit name'), findsOneWidget);
  });

  testWidgets('Korean sections', (tester) async {
    await _pump(tester, lang: 'ko');
    for (final t in ['캐릭터', '외형', '상점', '마력', '골드 디비전', '잠김', '메달 내역']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
  });

  testWidgets('Owned and Shop show a placeholder', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);
    for (final tab in ['Shop', 'Owned']) {
      await tester.tap(find.text(tab).first);
      await tester.pumpAndSettle();
      expect(find.text('Coming soon'), findsOneWidget);
      expect(find.text('Shirt'), findsNothing);
      expect(
        tester.getSemantics(find.bySemanticsLabel(tab)),
        isSemantics(isSelected: true),
      );
    }
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    expect(find.text('Shirt'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('provider override changes the screen', (tester) async {
    const data = CharacterData(
      name: (en: 'Zed', ko: 'Zed'),
      items: [(slot: CharacterSlot.belt, state: ItemState.locked, price: 70)],
    );
    await _pump(
      tester,
      overrides: [characterDataProvider.overrideWithValue(data)],
    );
    expect(find.text('Zed'), findsOneWidget);
    expect(find.text('70'), findsOneWidget);
    expect(find.text('Shirt'), findsNothing);
  });
}
