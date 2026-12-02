import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class LanguageToggle extends ConsumerWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return SegmentedButton<String>(
      segments: [
        ButtonSegment(value: 'en', label: Text(l.english)),
        ButtonSegment(value: 'ko', label: Text(l.korean)),
      ],
      selected: {Localizations.localeOf(context).languageCode},
      onSelectionChanged: (s) =>
          ref.read(localeProvider.notifier).set(Locale(s.first)),
    );
  }
}
