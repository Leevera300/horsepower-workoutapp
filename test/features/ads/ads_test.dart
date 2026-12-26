import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/app.dart';
import 'package:horsepower/app/clock.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/pro_membership.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/data/workout_service.dart';
import 'package:horsepower/domain/medals.dart';
import 'package:horsepower/features/ads/ads.dart';
import 'package:horsepower/features/character/character_screen.dart';
import 'package:horsepower/features/summary/summary_screen.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/test_database.dart';
import '../../prefs.dart';
import '../screen_harness.dart';

class _FakeAds implements Ads {
  _FakeAds([this.result = AdResult.watched]);

  AdResult result;
  int shown = 0;
  int banners = 0;

  @override
  Future<AdResult> showRewarded(BuildContext context) async {
    shown++;
    return result;
  }

  @override
  Future<LoadedBanner?> loadBanner() async {
    banners++;
    return result == AdResult.unavailable
        ? null
        : (
            view: const SizedBox(key: Key('ad'), width: 320, height: 50),
            dispose: () => banners--,
          );
  }
}

class _ShopTab extends CharacterTabNotifier {
  @override
  CharacterTab build() => CharacterTab.shop;
}

final Override _shop = characterTabProvider.overrideWith(_ShopTab.new);

Finder _button(String key) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.byType(NeonButton),
);

Future<void> _tapButton(WidgetTester tester, String key) async {
  await tester.ensureVisible(_button(key));
  await tester.pumpAndSettle();
  await tester.tap(_button(key));
  await tester.pumpAndSettle();
}

Future<int> _balance(AppDatabase db) async =>
    medalBalance(await LedgerRepository(db).load());

/// The summary right after saving a first bench press: 20 + 20 medals.
Future<AppDatabase> _pumpSummary(
  WidgetTester tester,
  List<Override> overrides, {
  String lang = 'en',
  double scale = 1,
  double width = 390,
}) async {
  final (router: _, :db) = await pumpScreen(
    tester,
    const SummaryScreen(),
    lang: lang,
    scale: scale,
    width: width,
    overrides: overrides,
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(SummaryScreen)),
  );
  final summary = await container
      .read(workoutServiceProvider)
      .save(liftWorkout('bench_press', 80));
  container.read(lastSummaryProvider.notifier).show(summary);
  await tester.pumpAndSettle();
  return db;
}

Future<void> _pumpApp(WidgetTester tester, List<Override> overrides) async {
  final db = memoryDatabase();
  addTearDown(db.close);
  await ProfileRepository(db).save(sampleProfile);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        await prefsOverride(),
        databaseProvider.overrideWithValue(db),
        initialProfileProvider.overrideWithValue(sampleProfile),
        ...overrides,
      ],
      child: const HorsePowerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

void main() {
  final banner = find.byKey(const Key('adBanner'));

  testWidgets('free: an ad pays each bonus, three a day', (tester) async {
    final ads = _FakeAds();
    final (router: _, :db) = await pumpScreen(
      tester,
      const CharacterScreen(),
      overrides: [_shop, adsProvider.overrideWithValue(ads)],
    );
    expect(textWith('3 left today'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await _tapButton(tester, 'dailyBonus');
    }
    expect(ads.shown, 3);
    expect(await _balance(db), 15);
    expect(textWith('0 left today'), findsOneWidget);
    expect(tester.widget<NeonButton>(_button('dailyBonus')).onPressed, isNull);
  });

  testWidgets('Pro: the bonus comes at once, with the same limit', (
    tester,
  ) async {
    final ads = _FakeAds();
    final (router: _, :db) = await pumpScreen(
      tester,
      const CharacterScreen(),
      overrides: [
        _shop,
        adsProvider.overrideWithValue(ads),
        isProProvider.overrideWithValue(true),
      ],
    );
    expect(textWith('Watch an ad'), findsNothing);
    for (var i = 0; i < 3; i++) {
      await _tapButton(tester, 'dailyBonus');
    }
    expect(ads.shown, 0);
    expect(await _balance(db), 15);
    expect(tester.widget<NeonButton>(_button('dailyBonus')).onPressed, isNull);
  });

  for (final (result, message) in [
    (AdResult.closedEarly, 'Watch the ad to the end to get the medals.'),
    (
      AdResult.unavailable,
      'No ad available right now. Please try again later.',
    ),
  ]) {
    testWidgets('no medals when the ad is ${result.name}', (tester) async {
      final (router: _, :db) = await pumpScreen(
        tester,
        const CharacterScreen(),
        overrides: [_shop, adsProvider.overrideWithValue(_FakeAds(result))],
      );
      await _tapButton(tester, 'dailyBonus');
      expect(find.text(message), findsOneWidget);
      expect(await _balance(db), 0);
      expect(textWith('3 left today'), findsOneWidget);
    });
  }

  testWidgets('the sample ad pays only when watched to the end', (
    tester,
  ) async {
    final (router: _, :db) = await pumpScreen(
      tester,
      const CharacterScreen(),
      overrides: [_shop],
    );
    await tester.ensureVisible(_button('dailyBonus'));
    await tester.tap(_button('dailyBonus'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byKey(const Key('sampleAdClose')));
    await tester.pumpAndSettle();
    expect(await _balance(db), 0);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    await tester.ensureVisible(_button('dailyBonus'));
    await tester.tap(_button('dailyBonus'));
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.byKey(const Key('sampleAdClose')));
    await tester.pumpAndSettle();
    expect(await _balance(db), 5);
  });

  for (final pro in [false, true]) {
    testWidgets('doubles the workout once, pro: $pro', (tester) async {
      final ads = _FakeAds();
      final db = await _pumpSummary(tester, [
        adsProvider.overrideWithValue(ads),
        isProProvider.overrideWithValue(pro),
      ]);
      Text total() => tester.widget(find.byKey(const Key('summaryMedalTotal')));
      expect(total().data, '+40');
      expect(textWith(pro ? 'Get +40' : 'Watch an ad for +40'), findsOneWidget);
      await _tapButton(tester, 'doubleMedals');
      expect(ads.shown, pro ? 0 : 1);
      expect(await _balance(db), 80);
      expect(total().data, '+80');
      expect(find.byKey(const Key('doubleMedals')), findsNothing);
      expect(find.text('Workout medals x2'), findsOneWidget);
    });
  }

  testWidgets('banner: every tab but Log, until closed', (tester) async {
    var now = DateTime(2026, 12, 3, 12);
    final ads = _FakeAds();
    await _pumpApp(tester, [
      adsProvider.overrideWithValue(ads),
      clockProvider.overrideWithValue(() => now),
    ]);
    expect(banner, findsOneWidget);
    await _openTab(tester, 'Stats');
    expect(banner, findsOneWidget);
    await _openTab(tester, 'Log');
    expect(banner, findsNothing);
    expect(ads.banners, 0, reason: 'disposed');
    await _openTab(tester, 'Rankings');
    expect(banner, findsOneWidget);

    await tester.tap(find.byKey(const Key('adBannerClose')));
    await tester.pumpAndSettle();
    expect(banner, findsNothing);
    await _openTab(tester, 'Home');
    expect(banner, findsNothing);

    now = DateTime(2026, 12, 4, 8);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(banner, findsOneWidget);
  });

  testWidgets('no banner for Pro members, or without an ad', (tester) async {
    final ads = _FakeAds();
    await _pumpApp(tester, [
      adsProvider.overrideWithValue(ads),
      isProProvider.overrideWithValue(true),
    ]);
    expect(banner, findsNothing);
    expect(ads.banners, 0);
  });

  testWidgets('buying Pro removes the banner at once', (tester) async {
    final ads = _FakeAds();
    await _pumpApp(tester, [adsProvider.overrideWithValue(ads)]);
    expect(banner, findsOneWidget);
    final membership = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    ).read(proMembershipProvider.notifier);
    await membership.subscribe(ProPlan.monthly);
    await tester.pump();
    expect(banner, findsNothing);
    expect(ads.banners, 0, reason: 'disposed');
    await membership.endNow();
    await tester.pumpAndSettle();
    expect(banner, findsOneWidget);
  });

  testWidgets('no empty strip offline; back online it loads', (tester) async {
    final ads = _FakeAds(AdResult.unavailable);
    await _pumpApp(tester, [adsProvider.overrideWithValue(ads)]);
    expect(banner, findsNothing);
    ads.result = AdResult.watched;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(banner, findsOneWidget);
  });

  for (final (lang, scale, width) in layouts) {
    testWidgets('summary card fits: $lang $scale $width', (tester) async {
      await _pumpSummary(
        tester,
        [adsProvider.overrideWithValue(_FakeAds())],
        lang: lang,
        scale: scale,
        width: width,
      );
      expect(tester.takeException(), isNull);
      await scrollThrough(tester);
    });

    testWidgets('shop card fits: $lang $scale $width', (tester) async {
      await pumpScreen(
        tester,
        const CharacterScreen(),
        lang: lang,
        scale: scale,
        width: width,
        overrides: [_shop],
      );
      await scrollThrough(tester);
    });
  }
}
