import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/app.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/app/router.dart';
import 'package:material_ui/material_ui.dart';

class _HasProfile extends ProfileGate {
  @override
  bool build() => true;
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  bool profile = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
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
  testWidgets('onboarding gate', (tester) async {
    final c = await _pump(tester, profile: false);
    expect(_title('Welcome'), findsOneWidget);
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
    expect(_title('Welcome'), findsOneWidget);
    await _tap(tester, 'Next');
    expect(_title('Language'), findsOneWidget);
    await _tap(tester, 'Next');
    expect(_title('Profile setup'), findsOneWidget);
    await _tap(tester, 'Finish');

    expect(_title('Dashboard'), findsOneWidget);
    await _visit(tester, 'Settings', 'Settings');
    await _visit(tester, 'AI coach', 'AI coach');
    await _visit(tester, 'Stat: strength', 'Stat: strength');
    await _tap(tester, 'Add workout');
    expect(_title('Add workout'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await _visit(tester, 'Workout summary', 'Workout summary');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_title('Dashboard'), findsOneWidget);

    await _tab(tester, 'Log');
    expect(_title('Log'), findsOneWidget);
    await _tab(tester, 'Stats');
    expect(_title('Stats: overall'), findsOneWidget);
    await _visit(tester, 'Records', 'Records');
    await _visit(tester, 'Muscle map', 'Muscle map');
    await _tab(tester, 'Rankings');
    expect(_title('Rankings'), findsOneWidget);
    await _tab(tester, 'Character');
    expect(_title('Character'), findsOneWidget);
    await _visit(tester, 'Medal shop', 'Medal shop');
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
