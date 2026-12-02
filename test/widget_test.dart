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

Future<void> _visit(WidgetTester tester, String label, String title) async {
  await _tap(tester, label);
  expect(_title(title), findsOneWidget);
  await tester.pageBack();
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  void deviceLocale(WidgetTester tester, Locale l) {
    tester.platformDispatcher.localesTestValue = [l];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  }

  testWidgets('device locale ko starts in Korean', (tester) async {
    deviceLocale(tester, const Locale('ko', 'KR'));
    await _pump(tester);
    expect(_title('대시보드'), findsOneWidget);
  });

  testWidgets('unsupported device locale falls back to English', (
    tester,
  ) async {
    deviceLocale(tester, const Locale('ja'));
    await _pump(tester);
    expect(_title('Dashboard'), findsOneWidget);
  });

  testWidgets('switching language updates text without restart', (
    tester,
  ) async {
    final c = await _pump(tester);
    final router = c.read(routerProvider);
    await _tab(tester, 'Log');
    await _tab(tester, 'Dashboard');
    await _tap(tester, 'Settings');
    await tester.tap(find.text('Korean'));
    await tester.pumpAndSettle();
    expect(_title('설정'), findsOneWidget);
    await tester.tap(find.byType(BackButton)); // tooltip is localized
    await tester.pumpAndSettle();
    expect(_title('대시보드'), findsOneWidget);
    await _tab(tester, '기록'); // offstage branch rebuilt in Korean
    expect(_title('기록'), findsOneWidget);
    expect(identical(c.read(routerProvider), router), isTrue);
  });

  testWidgets('stored choice is restored and written', (tester) async {
    SharedPreferences.setMockInitialValues({'locale': 'ko'});
    final c = await _pump(tester);
    expect(_title('대시보드'), findsOneWidget);
    await _tap(tester, '설정');
    await tester.tap(find.text('영어'));
    await tester.pumpAndSettle();
    expect(_title('Settings'), findsOneWidget);
    expect(c.read(sharedPreferencesProvider).getString('locale'), 'en');
  });

  testWidgets('onboarding gate', (tester) async {
    final c = await _pump(tester, profile: false);
    expect(_title('Horsepower'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await _tap(tester, 'Next');
    await _tap(tester, 'Next');
    await _tap(tester, 'Finish');
    expect(_title('Dashboard'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    c.read(routerProvider).go('/welcome');
    await tester.pumpAndSettle();
    expect(_title('Dashboard'), findsOneWidget);
  });

  testWidgets('all 15 screens reachable', (tester) async {
    await _pump(tester, profile: false);
    expect(_title('Horsepower'), findsOneWidget);
    await _tap(tester, 'Next');
    expect(_title('Language'), findsOneWidget);
    await _tap(tester, 'Next');
    expect(_title('Profile Setup'), findsOneWidget);
    await _tap(tester, 'Finish');

    expect(_title('Dashboard'), findsOneWidget);
    await _visit(tester, 'Settings', 'Settings');
    await _visit(tester, 'AI Coach Preview', 'AI Coach Preview');
    await _visit(tester, 'Strength', 'Strength');
    await _tap(tester, 'Add Workout');
    expect(_title('Add Workout'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await _visit(tester, 'Workout Summary', 'Workout Summary');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_title('Dashboard'), findsOneWidget);

    await _tab(tester, 'Log');
    expect(_title('Log'), findsOneWidget);
    await _tab(tester, 'Stats');
    expect(_title('Overall'), findsOneWidget);
    await _visit(tester, 'Records', 'Records');
    await _visit(tester, 'Muscle Map', 'Muscle Map');
    await _tab(tester, 'Rankings');
    expect(_title('Rankings'), findsOneWidget);
    await _tab(tester, 'Character');
    expect(_title('Character'), findsOneWidget);
    await _visit(tester, 'Medal Shop', 'Medal Shop');
    expect(_title('Character'), findsOneWidget);
  });

  testWidgets('tab state is kept across tab switches', (tester) async {
    await _pump(tester);
    final before = tester.element(_title('Dashboard'));
    await _tab(tester, 'Log');
    expect(_title('Log'), findsOneWidget);
    expect(_title('Dashboard'), findsNothing); // offstage...
    expect(
      find.descendant(
        of: find.byType(AppBar, skipOffstage: false),
        matching: find.text('Dashboard', skipOffstage: false),
      ),
      findsOneWidget, // ...but still in the tree
    );
    await _tab(tester, 'Dashboard');
    expect(identical(tester.element(_title('Dashboard')), before), isTrue);
  });
}
