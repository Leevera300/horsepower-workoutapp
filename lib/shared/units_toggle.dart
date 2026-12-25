import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/preferences.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
import 'package:horsepower/shared/units.dart';
import 'package:material_ui/material_ui.dart';

class UnitsToggle extends ConsumerWidget {
  const UnitsToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SegmentedTabs<Units>(
    // The same in every language.
    options: const [(Units.metric, 'kg · km'), (Units.imperial, 'lb · mi')],
    selected: ref.watch(unitsProvider),
    onChanged: ref.read(unitsProvider.notifier).set,
  );
}
