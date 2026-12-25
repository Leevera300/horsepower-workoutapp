import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/pro_membership.dart';
import 'package:horsepower/features/pro/pro_screen.dart';
import 'package:horsepower/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../screen_harness.dart';

const _cancelled = [
  'monthly',
  '2026-12-01T00:00:00.000Z',
  '2027-01-01T00:00:00.000Z',
];
const List<String> _switching = [..._cancelled, 'yearly'];

void main() {
  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).last));

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('buying the yearly plan turns Pro on', (tester) async {
    await pumpScreen(tester, const ProScreen());
    expect(find.text('₩3,900 a month'), findsOneWidget);
    expect(find.text('₩29,000 a year'), findsOneWidget);
    expect(find.text('Save 38%'), findsOneWidget);
    expect(find.text('Test purchase: no money is charged.'), findsOneWidget);

    await tap(tester, 'proPlan-yearly');
    await tap(tester, 'proStart');
    expect(find.text('You are Pro'), findsOneWidget);
    expect(find.text('Pro, yearly'), findsOneWidget);
    expect(textWith('Renews on'), findsOneWidget);
    expect(container(tester).read(isProProvider), isTrue);
  });

  testWidgets('cancelling asks first, keeps Pro, and can be taken back', (
    tester,
  ) async {
    await pumpScreen(tester, const ProScreen());
    await tap(tester, 'proStart');

    await tap(tester, 'proCancel');
    await tester.tap(find.text('Keep Pro'));
    await tester.pumpAndSettle();
    expect(textWith('Renews on'), findsOneWidget);

    await tap(tester, 'proCancel');
    await tap(tester, 'proCancelConfirm');
    expect(textWith('Pro ends on'), findsOneWidget);
    expect(container(tester).read(isProProvider), isTrue);

    await tap(tester, 'proResume');
    expect(textWith('Renews on'), findsOneWidget);
  });

  testWidgets('switching the plan asks first and can be taken back', (
    tester,
  ) async {
    await pumpScreen(tester, const ProScreen());
    await tap(tester, 'proStart');
    await tap(tester, 'proSwitch');
    expect(find.text('Switch to yearly'), findsNWidgets(2));
    expect(textWith('₩29,000 a year'), findsOneWidget);
    await tap(tester, 'proSwitchConfirm');
    expect(textWith('Your plan changes on'), findsOneWidget);
    expect(find.text('Pro, monthly'), findsOneWidget);

    await tap(tester, 'proSwitchUndo');
    expect(textWith('Renews on'), findsOneWidget);
    expect(find.byKey(const Key('proSwitch')), findsOneWidget);
  });

  testWidgets('the test button goes back to free at once', (tester) async {
    await pumpScreen(tester, const ProScreen());
    await tap(tester, 'proStart');
    await tap(tester, 'proEndNow');
    expect(find.text('Train without ads'), findsOneWidget);
    expect(container(tester).read(isProProvider), isFalse);
  });

  testWidgets('an open screen follows a purchase without a restart', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      Column(
        children: [
          const Expanded(child: ProScreen()),
          Consumer(
            builder: (_, ref, _) =>
                ref.watch(isProProvider) ? const SizedBox() : const Text('AD'),
          ),
        ],
      ),
    );
    expect(find.text('AD'), findsOneWidget);
    await tap(tester, 'proStart');
    expect(find.text('AD'), findsNothing);
    await tap(tester, 'proCancel');
    await tap(tester, 'proCancelConfirm');
    expect(find.text('AD'), findsNothing);
    await tap(tester, 'proEndNow');
    expect(find.text('AD'), findsOneWidget);
  });

  testWidgets('Pro changes no stats, records or medals', (tester) async {
    await pumpScreen(
      tester,
      const ProScreen(),
      workouts: [liftWorkout('bench_press', 80)],
    );
    final c = container(tester);
    final keep = [
      c.listen(statsProvider, (_, _) {}),
      c.listen(standingRecordsProvider, (_, _) {}),
      c.listen(medalBalanceProvider, (_, _) {}),
    ];
    await tester.pumpAndSettle();
    final free = [for (final s in keep) s.read()];
    expect(c.read(statsProvider).overall, greaterThan(0));
    expect(c.read(standingRecordsProvider), isNotEmpty);
    await tap(tester, 'proStart');
    expect([for (final s in keep) s.read()], free);
  });

  testWidgets('Settings names the plan', (tester) async {
    await pumpScreen(tester, const SettingsScreen());
    expect(find.text('Free plan'), findsOneWidget);
    await container(tester)
        .read(proMembershipProvider.notifier)
        .subscribe(ProPlan.monthly);
    await tester.pumpAndSettle();
    expect(find.text('Pro, monthly'), findsOneWidget);
  });

  testWidgets('Settings says when a cancelled plan ends', (tester) async {
    await pumpScreen(
      tester,
      const SettingsScreen(),
      prefs: {'proMembership': _cancelled},
    );
    expect(textWith('Cancelled, ends on 2027-01-01'), findsOneWidget);
  });

  for (final (lang, scale, width) in layouts) {
    testWidgets('a waiting switch fits $lang x$scale at $width', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const ProScreen(),
        lang: lang,
        scale: scale,
        width: width,
        prefs: {'proMembership': _switching},
      );
      await scrollThrough(tester);
      expect(tester.takeException(), isNull);
    });
    for (final cancelled in [false, true]) {
      testWidgets('fits $lang x$scale at $width, cancelled: $cancelled', (
        tester,
      ) async {
        await pumpScreen(
          tester,
          const ProScreen(),
          lang: lang,
          scale: scale,
          width: width,
          prefs: {if (cancelled) 'proMembership': _cancelled},
        );
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('proResume'), skipOffstage: false),
          cancelled ? findsOneWidget : findsNothing,
        );
        await scrollThrough(tester);
      });
    }
  }
}
