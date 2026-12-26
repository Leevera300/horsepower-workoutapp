import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/app/app.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/profile_gate.dart';
import 'package:horsepower/app/router.dart';
import 'package:horsepower/data/database.dart';
import 'package:horsepower/data/ledger_repository.dart';
import 'package:horsepower/data/profile_repository.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/medal_transaction.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/test_database.dart';

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  bool profile = true,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final db = memoryDatabase();
  addTearDown(db.close);
  if (profile) await ProfileRepository(db).save(sampleProfile);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        if (profile) initialProfileProvider.overrideWithValue(sampleProfile),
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

Finder get _welcome => find.byKey(const Key('welcome'));

Future<void> _enter(WidgetTester tester, String key, String text) async {
  final field = find.byKey(Key(key));
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String label) async {
  final chip = find.text(label);
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

/// Fills the profile form and saves it.
Future<void> _fillProfile(
  WidgetTester tester, {
  String male = 'Male',
  String goal = 'Build muscle',
  String experience = 'Beginner',
  String equipment = 'Barbell',
  String save = 'Save profile',
}) async {
  await _enter(tester, 'profileName', ' Kim ');
  await _choose(tester, male);
  await _enter(tester, 'profileAge', '30');
  await _enter(tester, 'profileHeight', '178,5');
  await _enter(tester, 'profileWeight', '92.4');
  await _choose(tester, goal);
  await _choose(tester, experience);
  await _choose(tester, equipment);
  await tester.ensureVisible(find.widgetWithText(FilledButton, save));
  await tester.pumpAndSettle();
  await _tap(tester, save);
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
    expect(_welcome, findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    c.read(routerProvider).go('/dashboard');
    await tester.pumpAndSettle();
    expect(_welcome, findsOneWidget);
    await _tap(tester, 'Get started');
    await _tap(tester, 'Next');
    await _fillProfile(tester);
    expect(_home, findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    final saved = (await c.read(profileRepositoryProvider).load())!;
    expect(saved.name, 'Kim');
    expect(saved.gender, Gender.male);
    expect(saved.age, 30);
    expect(saved.heightCm, 178.5);
    expect(saved.weightKg, 92.4);
    expect(saved.goal, TrainingGoal.muscle);
    expect(saved.trainingExperience, TrainingExperience.beginner);
    expect(saved.equipment, [Equipment.barbell]);
    c.read(routerProvider).go('/welcome');
    await tester.pumpAndSettle();
    expect(_home, findsOneWidget);
    // Emptying the database sends the app back to Welcome.
    await c.read(databaseProvider).reset();
    await tester.pumpAndSettle();
    expect(_welcome, findsOneWidget);
  });

  testWidgets('first launch to Home in Korean', (tester) async {
    phone(tester);
    final c = await _pump(tester, profile: false);
    await _tap(tester, 'Get started');
    await tester.tap(find.text('한국어'));
    await tester.pumpAndSettle();
    expect(_title('언어'), findsOneWidget);
    await _tap(tester, '다음');
    expect(_title('프로필 설정'), findsOneWidget);
    await _fillProfile(
      tester,
      male: '남성',
      goal: '근육 키우기',
      experience: '초급',
      equipment: '바벨',
      save: '프로필 저장',
    );
    expect(find.text('이번 주 운동'), findsOneWidget);
    expect(await c.read(profileRepositoryProvider).load(), isNotNull);
  });

  testWidgets('profile form validates and derives the classes', (tester) async {
    phone(tester);
    final c = await _pump(tester, profile: false);
    await _tap(tester, 'Get started');
    await _tap(tester, 'Next');
    String derived() =>
        tester.widget<Text>(find.byKey(const Key('profileDerived'))).data!;
    expect(derived(), 'Weight class: —\nAge group: —');

    await tester.ensureVisible(find.text('Save profile'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Save profile');
    expect(find.text('Enter your name'), findsOneWidget);
    expect(find.text('Choose one'), findsNWidgets(3));
    expect(find.text('Enter a whole number from 13 to 100'), findsOneWidget);
    expect(find.text('Enter a number from 100 to 250'), findsOneWidget);
    expect(find.text('Enter a number from 30 to 300'), findsOneWidget);

    for (final (age, weight) in [('12', '29,9'), ('101', '301')]) {
      await _enter(tester, 'profileAge', age);
      await _enter(tester, 'profileWeight', weight);
      expect(derived(), 'Weight class: —\nAge group: —');
    }
    await _enter(tester, 'profileAge', '13');
    await _enter(tester, 'profileWeight', '30,0');
    expect(derived(), 'Weight class: Under 50 kg\nAge group: Under 18');
    expect(find.text('Enter a number from 30 to 300'), findsNothing);
    expect(await c.read(profileRepositoryProvider).load(), isNull);
  });

  for (final (locale, width, scale) in [
    (const Locale('en'), 390.0, 1.3),
    (const Locale('ko'), 390.0, 1.3),
    (const Locale('en'), 360.0, 1.0),
    (const Locale('ko'), 360.0, 1.3),
  ]) {
    testWidgets('onboarding fits $locale at $width x$scale', (tester) async {
      tester.view.physicalSize = Size(width * 3, 700 * 3);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      deviceLocale(tester, locale);
      final c = await _pump(tester, profile: false);
      final router = c.read(routerProvider);
      expect(tester.takeException(), isNull);
      for (final path in ['/welcome/language', '/welcome/language/profile']) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      // With every error showing, too.
      final save = find.byType(FilledButton);
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('all 16 screens reachable', (tester) async {
    phone(tester);
    final c = await _pump(tester, profile: false);
    expect(_welcome, findsOneWidget);
    await _tap(tester, 'Get started');
    expect(_title('Language'), findsOneWidget);
    await _tap(tester, 'Next');
    expect(_title('Profile Setup'), findsOneWidget);
    await _fillProfile(tester);

    expect(_home, findsOneWidget);
    await _visit(tester, () async {
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
    }, 'Settings');
    await _visit(
      tester,
      () => _tapHome(tester, find.text('Leg Day')),
      'Coach Preview',
    );
    await _visit(
      tester,
      () => _tapHome(tester, find.text('Strength')),
      'Strength',
    );
    // Recent workout opens the Log tab; its calendar icon opens the list.
    await _tapHome(tester, find.text('Recent workout'));
    expect(find.byKey(const Key('log')), findsOneWidget);
    await tester.tap(find.byTooltip('Calendar'));
    await tester.pumpAndSettle();
    expect(_title('Workout History'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    // Detail, edit and summary need a workout or a save; push them directly.
    for (final (path, title) in [
      ('/workout/none', 'Workout Log'),
      ('/workout/none/edit', 'Edit Workout'),
      ('/workout-summary', 'Workout Summary'),
    ]) {
      unawaited(c.read(routerProvider).push(path));
      await tester.pumpAndSettle();
      expect(_title(title), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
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
    await tester.ensureVisible(find.text('Buy medals & history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buy medals & history'));
    await tester.pumpAndSettle();
    expect(_title('Buy medals & history'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('character')), findsOneWidget);
    // /medal-shop is the Character tab's Shop.
    c.read(routerProvider).go('/medal-shop');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('character')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('characterShop_frame_neon')),
      findsOneWidget,
    );
  });

  testWidgets('edit profile keeps id and createdAt', (tester) async {
    phone(tester);
    final c = await _pump(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    expect(_title('Edit profile'), findsOneWidget);
    await _enter(tester, 'profileName', 'Sam');
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Save profile'),
    );
    await tester.pumpAndSettle();
    await _tap(tester, 'Save profile');
    expect(_title('Settings'), findsOneWidget);
    final saved = (await c.read(profileRepositoryProvider).load())!;
    expect(saved.name, 'Sam');
    expect(saved.id, sampleProfile.id);
    expect(saved.createdAt.isAtSameMomentAs(sampleProfile.createdAt), isTrue);
  });

  testWidgets('reset needs a second tap and returns to onboarding', (
    tester,
  ) async {
    phone(tester);
    PackageInfo.setMockInitialValues(
      appName: 'Horsepower',
      packageName: 'horsepower',
      version: '1.2.3',
      buildNumber: '4',
      buildSignature: '',
    );
    final c = await _pump(tester);
    final db = c.read(databaseProvider);
    await c.read(ledgerRepositoryProvider).append([
      MedalTransaction(
        id: 'm',
        amount: 20,
        reason: MedalReason.workoutLogged,
        createdAt: DateTime.utc(2026, 12, 2),
      ),
    ]);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(find.text('Version 1.2.3 (4)'), findsOneWidget);

    await tester.tap(find.text('Reset all data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await c.read(profileRepositoryProvider).load(), isNotNull);

    await tester.tap(find.text('Reset all data'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settingsResetConfirm')));
    await tester.pumpAndSettle();
    expect(_welcome, findsOneWidget);
    for (final table in db.allTables) {
      if (table == db.exercises) continue;
      expect(await db.select(table).get(), isEmpty, reason: '$table');
    }
  });

  testWidgets('an unknown address opens Home', (tester) async {
    phone(tester);
    await _pump(tester);
    ProviderScope.containerOf(tester.element(_home))
        .read(routerProvider)
        .go('/nope');
    await tester.pumpAndSettle();
    expect(_home, findsOneWidget);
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
