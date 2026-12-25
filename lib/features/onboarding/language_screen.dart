import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/units_toggle.dart';
import 'package:material_ui/material_ui.dart';

class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final selected = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(l.language)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            // Each language is named in itself.
            for (final (code, name) in [
              ('en', l.welcomeEnglish),
              ('ko', l.welcomeKorean),
            ]) ...[
              _Choice(
                name: name,
                selected: code == selected,
                onTap: () =>
                    ref.read(localeProvider.notifier).set(Locale(code)),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            PanelCard(
              icon: Icons.straighten,
              title: l.settingsUnits,
              child: const UnitsToggle(),
            ),
            const SizedBox(height: AppSpacing.xl),
            NeonButton(
              label: l.next,
              onPressed: () => context.go('/welcome/language/profile'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: name,
    onTap: onTap,
    excludeSemantics: true,
    child: NeonFrame(
      accent: selected ? AppColors.primary : AppColors.outline,
      fill: selected ? AppColors.primaryDim : AppColors.panel,
      glow: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.panel),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 40,
              horizontal: AppSpacing.lg,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                ),
                Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  size: 32,
                  color: selected ? AppColors.primary : AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
