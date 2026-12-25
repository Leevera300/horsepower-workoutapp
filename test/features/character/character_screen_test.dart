import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/app/preferences.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/character_repository.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/shop_service.dart';
import 'package:horsepower/domain/character_catalog.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:horsepower/features/character/character_screen.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/l10n/app_localizations_en.dart';
import 'package:horsepower/l10n/app_localizations_ko.dart';
import 'package:horsepower/shared/character_stage.dart';
import 'package:horsepower/shared/item_name.dart';
import 'package:horsepower/shared/medal_balance_pill.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/test_database.dart';
import '../../prefs.dart';
import '../screen_harness.dart' show textWith;

Future<AppDatabase> _database({int medals = 0}) async {
  final db = memoryDatabase();
  addTearDown(db.close);
  await ProfileRepository(db).save(sampleProfile);
  if (medals != 0) {
    await LedgerRepository(db).append([
      MedalTransaction(
        id: 'seed',
        amount: medals,
        reason: MedalReason.workoutLogged,
        createdAt: DateTime.utc(2026, 12, 2),
      ),
    ]);
  }
  return db;
}

Future<void> _pump(
  WidgetTester tester, {
  AppDatabase? db,
  String lang = 'en',
  double scale = 1,
  double width = 390,
  Widget home = const Scaffold(body: CharacterScreen()),
}) async {
  tester.view.physicalSize = Size(width * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final database = db ?? await _database();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        await prefsOverride(),
        databaseProvider.overrideWithValue(database),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 3, 12)),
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
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Finder _in(String key, String text) =>
    find.descendant(of: find.byKey(ValueKey(key)), matching: find.text(text));

Finder _shop(String id) => find.byKey(ValueKey('characterShop_$id'));

Finder _worn(String id) => find.byKey(ValueKey('characterWorn_$id'));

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
          final db = await _database(medals: 160);
          await _pump(tester, db: db, lang: lang, scale: scale, width: width);
          expect(_perRow(tester), width == 390 && scale == 1 ? 4 : 3);
          final container = ProviderScope.containerOf(
            tester.element(find.byType(CharacterScreen)),
          );
          for (final tab in CharacterTab.values) {
            container.read(characterTabProvider.notifier).select(tab);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
          // The longest sheet.
          container
              .read(characterTabProvider.notifier)
              .select(CharacterTab.appearance);
          await tester.pumpAndSettle();
          await _tap(tester, find.byKey(const ValueKey(CharacterSlot.shirt)));
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('a new user wears the starter items', (tester) async {
    await _pump(tester);
    for (final t in ['Alex', 'Rookie Division', 'Iron Shirt', 'Black Shorts']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    // No shoes bought: plain ones, not bare feet.
    expect(find.text('Plain'), findsOneWidget);
    expect(find.text('Empty'), findsNWidgets(5));
    expect(_worn('shirt_iron'), findsOneWidget);
    expect(_worn('shorts_black'), findsOneWidget);
    expect(find.byKey(const Key('characterBackground')), findsNothing);
  });

  testWidgets('Korean', (tester) async {
    await _pump(tester, lang: 'ko');
    for (final t in ['캐릭터', '외형', '상점', '루키 디비전', '메달 내역']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('비어 있음'), findsNWidgets(5));
  });

  testWidgets('buy, equip and see it in the preview', (tester) async {
    final db = await _database(medals: 400);
    await _pump(tester, db: db);
    await _tap(tester, find.text('Shop'));
    // Starter items are not for sale.
    expect(
      find.byKey(const ValueKey('characterShop_shirt_iron')),
      findsNothing,
    );

    Future<void> buy(String id) async {
      await _tap(tester, _in('characterShop_$id', 'Buy'));
      await _tap(tester, find.byKey(const Key('characterBuyConfirm')));
    }

    Future<void> later() => _tap(tester, find.text('Later'));

    await buy('bg_arena');
    await later();
    await buy('shoes_gold');
    await later();
    final pill = find.byType(MedalBalancePill);
    expect(
      find.descendant(of: pill, matching: find.text('100')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('characterShop_bg_arena')), findsNothing);
    // Bought but not worn yet.
    expect(find.byKey(const Key('characterBackground')), findsNothing);
    expect(_worn('shoes_gold'), findsNothing);

    await _tap(tester, find.text('Owned').first);
    await _tap(tester, _in('characterOwned_bg_arena', 'Equip'));
    await _tap(tester, _in('characterOwned_shoes_gold', 'Equip'));
    expect(find.byKey(const Key('characterBackground')), findsOneWidget);
    expect(_worn('shoes_gold'), findsOneWidget);

    // A starter item stays off once unequipped.
    await _tap(tester, _in('characterOwned_shirt_iron', 'Unequip'));
    expect(_worn('shirt_iron'), findsNothing);
    await _tap(tester, _in('characterOwned_shirt_iron', 'Equip'));
    expect(_worn('shirt_iron'), findsOneWidget);
  });

  testWidgets('owning an item unlocks its colours', (tester) async {
    final db = await _database(medals: 600);
    await _pump(tester, db: db);
    await _tap(tester, find.text('Shop'));
    // The iron shirt is a starter; the belt is not owned yet.
    expect(_shop('shirt_iron_gold'), findsOneWidget);
    expect(_shop('belt_elite_ocean'), findsNothing);
    await _tap(tester, _in('characterShop_belt_elite', 'Buy'));
    await _tap(tester, find.byKey(const Key('characterBuyConfirm')));
    await _tap(tester, find.text('Later'));
    expect(_shop('belt_elite_ocean'), findsOneWidget);

    await _tap(tester, _in('characterShop_shirt_iron_crimson', 'Buy'));
    expect(textWith('Crimson Shirt costs 300 medals.'), findsOneWidget);
    await _tap(tester, find.byKey(const Key('characterBuyConfirm')));
    await _tap(tester, find.byKey(const Key('characterWearNow')));
    expect(_worn('shirt_iron_crimson'), findsOneWidget);
    expect(_worn('shirt_iron'), findsNothing);
  });

  testWidgets('shop and wardrobe buttons say which item', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, db: await _database(medals: 100));
    expect(find.bySemanticsLabel('Unequip: Iron Shirt'), findsNothing);
    await _tap(tester, find.text('Shop'));
    await tester.ensureVisible(_shop('gloves_power'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Buy: Power Gloves'), findsOneWidget);
    expect(find.bySemanticsLabel('Locked: Neon Shirt'), findsOneWidget);
    await _tap(tester, find.text('Owned').first);
    expect(find.bySemanticsLabel('Unequip: Iron Shirt'), findsOneWidget);
    handle.dispose();
  });

  test('every colour belongs to an item with a picture', () {
    final colored = characterCatalog.where((i) => i.colorOf != null);
    expect(colored, hasLength(22));
    expect({for (final i in characterCatalog) i.id}, hasLength(35));
    for (final i in colored) {
      expect(catalogItem(i.colorOf)!.colorOf, isNull);
      expect(File('assets/images/items/${i.colorOf}.png').existsSync(), isTrue);
    }
    for (final l in [AppLocalizationsEn(), AppLocalizationsKo()]) {
      expect({
        for (final i in characterCatalog) itemName(l, i.id),
      }, hasLength(35));
    }
  });

  testWidgets('a bought item can be worn right away', (tester) async {
    await _pump(tester, db: await _database(medals: 200));
    await _tap(tester, find.text('Shop'));
    await _tap(tester, _in('characterShop_shoes_gold', 'Buy'));
    await _tap(tester, find.byKey(const Key('characterBuyConfirm')));
    await _tap(tester, find.byKey(const Key('characterWearNow')));
    expect(_worn('shoes_gold'), findsOneWidget);
    // It is drawn on the character with its own picture.
    final image = tester.widget<Image>(_worn('shoes_gold')).image as AssetImage;
    expect(image.assetName, 'assets/images/character/male/shoes_gold.png');
  });

  testWidgets('a debt shows as zero and is added to the price', (tester) async {
    await _pump(tester, db: await _database(medals: -70));
    expect(
      find.descendant(
        of: find.byType(MedalBalancePill),
        matching: find.text('0'),
      ),
      findsOneWidget,
    );
    await _tap(tester, find.text('Shop'));
    expect(_in('characterShop_shoes_gold', 'Need 190 more'), findsOneWidget);
  });

  testWidgets('swimwear shows only once every garment is off', (tester) async {
    Finder under(String slot) => find.byKey(ValueKey('characterUnder_$slot'));
    Future<void> show(List<String> ids) => _pump(
      tester,
      home: CharacterFigure({
        for (final id in ids) catalogItem(id)!.slot: catalogItem(id)!,
      }, height: 300),
    );

    await show(['shirt_iron', 'gloves_power']);
    for (final slot in ['shoes', 'shirt', 'gloves']) {
      expect(under(slot), findsOneWidget);
      for (final figure in Figure.values) {
        final path = 'assets/images/character/${figure.name}/under_$slot.png';
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
    expect(under('shorts'), findsNothing);

    await show([]);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('the slot sheet equips and unequips', (tester) async {
    await _pump(tester);
    await _tap(tester, find.byKey(const ValueKey(CharacterSlot.shirt)));
    await _tap(tester, _in('characterOwned_shirt_iron', 'Unequip'));
    expect(_worn('shirt_iron'), findsNothing);
    await _tap(tester, find.byKey(const ValueKey(CharacterSlot.gloves)));
    await _tap(tester, find.text('Go to Shop'));
    expect(
      find.byKey(const ValueKey('characterShop_gloves_power')),
      findsOneWidget,
    );
  });

  testWidgets('cannot buy without enough medals', (tester) async {
    final db = await _database(medals: 80);
    await _pump(tester, db: db);
    await _tap(tester, find.text('Shop'));
    expect(_in('characterShop_shoes_gold', 'Need 40 more'), findsOneWidget);
    final button = find.descendant(
      of: find.byKey(const ValueKey('characterShop_shoes_gold')),
      matching: find.byType(OutlinedButton),
    );
    expect(tester.widget<OutlinedButton>(button).onPressed, isNull);

    final c = ProviderScope.containerOf(
      tester.element(find.byType(CharacterScreen)),
    );
    final shop = c.read(shopServiceProvider);
    await expectLater(
      shop.buy(catalogItem('shoes_gold')!),
      throwsA(isA<InsufficientMedals>()),
    );
    await expectLater(
      shop.equip(catalogItem('shoes_gold')!),
      throwsA(isA<NotOwned>()),
    );
    await expectLater(
      shop.buy(catalogItem('shirt_iron')!),
      throwsA(isA<AlreadyOwned>()),
    );
    expect(await LedgerRepository(db).load(), hasLength(1));
    expect(await db.select(db.characterItems).get(), isEmpty);
  });

  testWidgets('cannot buy twice', (tester) async {
    final db = await _database(medals: 500);
    final shop = ShopService(
      db,
      CharacterRepository(db),
      LedgerRepository(db),
      () => DateTime.utc(2026, 12, 3),
    );
    final item = catalogItem('belt_elite')!;
    await shop.buy(item);
    await expectLater(shop.buy(item), throwsA(isA<AlreadyOwned>()));
    expect(medalBalance(await LedgerRepository(db).load()), 350);
  });
}
