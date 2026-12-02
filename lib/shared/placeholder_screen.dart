import 'package:go_router/go_router.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/language_toggle.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:material_ui/material_ui.dart';

typedef Lookup = String Function(AppLocalizations l);

/// Takes lookups, not strings: a locale change rebuilds mounted screens.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    required this.title,
    this.links = const [],
    this.languageToggle = false,
    this.onDone,
    super.key,
  });

  final Lookup title;
  final List<(Lookup label, String location)> links;
  final bool languageToggle;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title(l))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (languageToggle)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: LanguageToggle(),
            ),
          for (final (label, location) in links)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: NeonButton(
                label: label(l),
                onPressed: () => context.push(location),
              ),
            ),
          if (onDone != null) NeonButton(label: l.finish, onPressed: onDone),
        ],
      ),
    );
  }
}
