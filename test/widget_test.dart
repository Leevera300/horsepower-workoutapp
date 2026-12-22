import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/app.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/app/router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _HasProfile extends ProfileGate {
  @override
  bool build() => true;
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  bool profile = true,
}) async {
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        if (profile) hasProfileProvider.overrideWith(_HasProfile.new),
      ],
      child: const HorsePowerApp(),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
}

Finder _title(String t) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(t));

Finder get _home => find.byKey(const Key('home'));

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(FilledButton, label));
  await tester.pumpAndSettle();
}

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

/// Taps something on Home, scrolling it into view first.
Future<void> _tapHome(WidgetTester tester, Finder f) async {
  final scrollable = find.byType(Scrollable).first;
  await tester.drag(scrollable, const Offset(0, 5000)); // back to the top
  await tester.scrollUntilVisible(f, 200, scrollable: scrollable);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _visit(
  WidgetTester tester,
  Future<void> Function() go,
  String title,
) async {
  await go();
  expect(_title(title), findsOneWidget);
  await tester.pageBack();
  await tester.pumpAndSettle();
  expect(_home, findsOneWidget);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  void deviceLocale(WidgetTester tester, Locale l) {
    tester.platformDispatcher.localesTestValue = [l];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  }

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('device locale ko starts in Korean', (tester) async {
    phone(tester);
    deviceLocale(tester, const Locale('ko', 'KR'));
    await _pump(tester);
    expect(_home, findsOneWidget);
    expect(find.text('이번 주 운동'), findsOneWidget);
  });

  testWidgets('unsupported device locale falls back to English', (
    tester,
  ) async {
    phone(tester);
    deviceLocale(tester, const Locale('ja'));
    await _pump(tester);
    expect(find.text('This week'), findsOneWidget);
  });

  testWidgets('switching language updates text without restart', (
    tester,
  ) async {
    phone(tester);
    final c = await _pump(tester);
    final router = c.read(routerProvider);
    await _tab(tester, 'Log');
    await _tab(tester, 'Home');
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Korean'));
    await tester.pumpAndSettle();
    expect(_title('설정'), findsOneWidget);
    await tester.tap(find.byType(BackButton)); // tooltip is localized
    await tester.pumpAndSettle();
    expect(find.text('이번 주 운동'), findsOneWidget);
    await _tab(tester, '운동 기록'); // offstage branch rebuilt in Korean
    expect(
      find.descendant(
        of: find.byKey(const Key('log')),
        matching: find.text('운동 저장'),
      ),
      findsOneWidget,
    );
    expect(identical(c.read(routerProvider), router), isTrue);
  });

  testWidgets('stored choice is restored and written', (tester) async {
    phone(tester);
    SharedPreferences.setMockInitialValues({'locale': 'ko'});
    final c = await _pump(tester);
    expect(find.text('이번 주 운동'), findsOneWidget);
    await tester.tap(find.byTooltip('설정'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('영어'));
    await tester.pumpAndSettle();
    expect(_title('Settings'), findsOneWidget);
    expect(c.read(sharedPreferencesProvider).getString('locale'), 'en');
  });

  testWidgets('onboarding gate', (tester) async {
    phone(tester);
    final c = await _pump(tester, profile: false);
    expect(_title('Horsepower'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await _tap(tester, 'Next');
    await _tap(tester, 'Next');
    await _tap(tester, 'Finish');
    expect(_home, findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    c.read(routerProvider).go('/welcome');
    await tester.pumpAndSettle();
    expect(_home, findsOneWidget);
  });

  testWidgets('all 16 screens reachable', (tester) async {
    phone(tester);
    final c = await _pump(tester, profile: false);
    expect(_title('Horsepower'), findsOneWidget);
    await _tap(tester, 'Next');
    expect(_title('Language'), findsOneWidget);
    await _tap(tester, 'Next');
    expect(_title('Profile Setup'), findsOneWidget);
    await _tap(tester, 'Finish');

    expect(_home, findsOneWidget);
    await _visit(tester, () async {
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
    }, 'Settings');
    await _visit(
      tester,
      () => _tapHome(tester, find.text('Lower Body & Core')),
      'AI Coach Preview',
    );
    await _visit(
      tester,
      () => _tapHome(tester, find.text('Strength')),
      'Strength',
    );
    // Recent workout opens the Log tab; Add Workout is pushed directly.
    await _tapHome(tester, find.text('Recent workout'));
    expect(find.byKey(const Key('log')), findsOneWidget);
    unawaited(c.read(routerProvider).push('/add-workout'));
    await tester.pumpAndSettle();
    expect(_title('Add Workout'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await _tap(tester, 'Workout Summary');
    expect(_title('Workout Summary'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('log')), findsOneWidget);

    await _tab(tester, 'Stats');
    expect(find.byKey(const Key('stats')), findsOneWidget);
    await tester.tap(find.byKey(const Key('statsStat_endurance')));
    await tester.pumpAndSettle();
    expect(_title('Endurance'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('View All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View All'));
    await tester.pumpAndSettle();
    expect(_title('Records'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    unawaited(c.read(routerProvider).push('/muscle-map'));
    await tester.pumpAndSettle();
    expect(_title('Muscle Map'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tab(tester, 'Rankings');
    expect(find.byKey(const Key('rankings')), findsOneWidget);
    await _tab(tester, 'Character');
    expect(find.byKey(const Key('character')), findsOneWidget);
    // Nothing links to the Medal Shop yet, so push it directly.
    unawaited(c.read(routerProvider).push('/medal-shop'));
    await tester.pumpAndSettle();
    expect(_title('Medal Shop'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('character')), findsOneWidget);
  });

  testWidgets('tab state is kept across tab switches', (tester) async {
    phone(tester);
    await _pump(tester);
    final before = tester.element(_home);
    await _tab(tester, 'Log');
    expect(find.byKey(const Key('log')), findsOneWidget);
    expect(_home, findsNothing); // offstage...
    expect(_home.hitTestable(), findsNothing);
    expect(find.byKey(const Key('home'), skipOffstage: false), findsOneWidget);
    await _tab(tester, 'Home');
    expect(identical(tester.element(_home), before), isTrue);
  });
}
