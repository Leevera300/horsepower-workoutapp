import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/preferences.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
import 'package:horsepower/shared/units.dart';
import 'package:material_ui/material_ui.dart';

class UnitsToggle extends ConsumerWidget {
  const UnitsToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final units = ref.watch(unitsProvider);
    final set = ref.read(unitsProvider.notifier).set;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.weightColumn),
        const SizedBox(height: AppSpacing.xs),
        SegmentedTabs<bool>(
          // The same in every language.
          options: const [(false, 'kg'), (true, 'lb')],
          selected: units.pounds,
          onChanged: (v) =>
              set(Units(pounds: v, miles: units.miles, inches: units.inches)),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(l.distance),
        const SizedBox(height: AppSpacing.xs),
        SegmentedTabs<bool>(
          options: const [(false, 'km'), (true, 'mi')],
          selected: units.miles,
          onChanged: (v) =>
              set(Units(pounds: units.pounds, miles: v, inches: units.inches)),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(l.height),
        const SizedBox(height: AppSpacing.xs),
        SegmentedTabs<bool>(
          options: const [(false, 'cm'), (true, 'in')],
          selected: units.inches,
          onChanged: (v) =>
              set(Units(pounds: units.pounds, miles: units.miles, inches: v)),
        ),
      ],
    );
  }
}
