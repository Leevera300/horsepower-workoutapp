import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/features/log/log_screen.dart';
import 'package:horsepower/features/log/sample_log_data.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

Future<GoRouter> _pump(
  WidgetTester tester, {
  String lang = 'en',
  double scale = 1,
  List<Override> overrides = const [],
  GoRouter? shared,
}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router =
      shared ??
      GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: LogScreen()),
          ),
          GoRoute(path: '/dashboard', builder: (_, _) => const Text('DASH')),
        ],
      );
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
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
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _bottom(WidgetTester tester, String save) async {
  await tester.scrollUntilVisible(
    find.text(save),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  expect(find.text(save), findsOneWidget);
}

void main() {
  for (final (lang, running, save, distance) in [
    ('en', 'Running', 'Save Workout', 'Distance'),
    ('ko', '러닝', '운동 저장', '거리'),
  ]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('no overflow $lang x$scale', (tester) async {
        await _pump(tester, lang: lang, scale: scale);
        expect(tester.takeException(), isNull);
        await _bottom(tester, save);
        await tester.scrollUntilVisible(
          find.text(running).first,
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text(running).first);
        await tester.pumpAndSettle();
        expect(find.text(distance), findsOneWidget);
        await _bottom(tester, save);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('locale switch re-seeds untouched sample text', (tester) async {
    final router = await _pump(tester);
    final fields = find.byType(TextField);
    await _pump(tester, lang: 'ko', shared: router);
    expect(tester.widget<TextField>(fields.at(0)).controller!.text, '푸시 데이');
    expect(
      tester.widget<TextField>(fields.at(1)).controller!.text,
      '오늘 컨디션 좋음. 어깨가 약간 뻐근함.',
    );
  });

  testWidgets('locale switch keeps typed text', (tester) async {
    final router = await _pump(tester);
    await tester.enterText(find.byType(TextField).at(0), 'Leg Day');
    await _pump(tester, lang: 'ko', shared: router);
    expect(find.text('Leg Day'), findsOneWidget);
  });

  testWidgets('English sections', (tester) async {
    await _pump(tester);
    for (final t in [
      'Log Workout',
      'Workout',
      'Running',
      'Chest',
      'Shoulders',
      'Triceps',
      'Bench Press',
      '80 kg',
      '85 kg',
      '90 kg',
      'Add Set',
      'Add exercise',
      '2026-11-09 (Mon)',
    ]) {
      expect(find.text(t), findsWidgets, reason: t);
    }
    expect(find.byTooltip('Calendar'), findsOneWidget);
    await _bottom(tester, 'Save Workout');
  });

  testWidgets('Running tab', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Running'));
    await tester.pumpAndSettle();
    for (final t in ['Distance', 'Duration', 'Average Pace', '6:00 /km']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('0:30:00'), findsWidgets);
    expect(find.text('Add Set'), findsNothing);
    await tester.tap(find.text('Workout').first);
    await tester.pumpAndSettle();
    expect(find.text('Add Set'), findsOneWidget);
  });

  testWidgets('typing survives tab switch; Save does nothing', (tester) async {
    final router = await _pump(tester);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Leg Day');
    await tester.enterText(fields.at(1), 'Heavy');
    await tester.tap(find.text('Running'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Workout').first);
    await tester.pumpAndSettle();
    expect(find.text('Leg Day'), findsOneWidget);
    expect(find.text('Heavy'), findsOneWidget);
    await _bottom(tester, 'Save Workout');
    await tester.tap(find.text('Save Workout'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(router.routerDelegate.currentConfiguration.uri.toString(), '/');
  });

  testWidgets('provider override changes the screen', (tester) async {
    final d = LogData(
      date: DateTime(2026),
      workoutName: (en: 'A', ko: 'A'),
      notes: (en: 'B', ko: 'B'),
      exerciseName: (en: 'Deadlift', ko: '데드리프트'),
      muscles: const [],
      sets: const [],
      runDistanceKm: 1,
      runDuration: const Duration(minutes: 5),
      runPace: const Duration(minutes: 5),
    );
    await _pump(tester, overrides: [logDataProvider.overrideWithValue(d)]);
    expect(find.text('Deadlift'), findsOneWidget);
    expect(find.text('Bench Press'), findsNothing);
  });

  testWidgets('Korean labels and weekday', (tester) async {
    await _pump(tester, lang: 'ko');
    expect(find.text('세트 추가'), findsOneWidget);
    expect(find.text('2026-11-09 (월)'), findsOneWidget);
    await _bottom(tester, '운동 저장');
    await tester.tap(find.text('러닝'));
    await tester.pumpAndSettle();
    expect(find.text('평균 페이스'), findsOneWidget);
  });

  testWidgets('back goes to dashboard when nothing to pop', (tester) async {
    await _pump(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('DASH'), findsOneWidget);
  });
}
