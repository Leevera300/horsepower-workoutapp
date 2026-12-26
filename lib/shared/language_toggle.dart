import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/segmented_tabs.dart';
import 'package:material_ui/material_ui.dart';

class LanguageToggle extends ConsumerWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return SegmentedTabs<String>(
      options: [('en', l.english), ('ko', l.korean)],
      selected: Localizations.localeOf(context).languageCode,
      onChanged: (code) => ref.read(localeProvider.notifier).set(Locale(code)),
    );
  }
}
