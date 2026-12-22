import 'package:go_router/go_router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/asset_slot.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:material_ui/material_ui.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    final size = MediaQuery.sizeOf(context);
    final heroW = size.width - 2 * AppSpacing.xl;
    final heroH = (size.height * 0.46).clamp(220.0, 460.0);
    return Scaffold(
      key: const Key('welcome'),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: [
                const AssetSlot(AssetSlotName.logo, width: 72),
                const SizedBox(height: AppSpacing.sm),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l.appName.toUpperCase(),
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      letterSpacing: -0.5,
                      height: 1.1,
                    ),
                  ),
                ),
                Text(
                  l.appMarks,
                  style: t.headlineSmall?.copyWith(color: AppColors.primary),
                ),
                const SizedBox(height: AppSpacing.lg),
                NeonFrame(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.panel),
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        AssetSlot(
                          AssetSlotName.heroBackground,
                          width: heroW,
                          height: heroH,
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: AssetSlot(
                            AssetSlotName.character,
                            height: heroH * 0.8,
                            width: heroH * 0.8 * 2 / 3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  ko ? keepAll(l.welcomeSubtitle) : l.welcomeSubtitle,
                  textAlign: TextAlign.center,
                  style: t.titleMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: NeonButton(
                    label: l.getStarted,
                    onPressed: () => context.go('/welcome/language'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
