import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/locale.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/derived.dart';
import 'package:horsepower/data/pro_membership.dart';
import 'package:horsepower/domain/date_only.dart';
import 'package:horsepower/features/ads/ads.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// True on the day the user closed the banner.
final bannerHiddenProvider = NotifierProvider<BannerHiddenNotifier, bool>(
  BannerHiddenNotifier.new,
);

class BannerHiddenNotifier extends Notifier<bool> {
  static const _key = 'adBannerHiddenOn';

  @override
  bool build() =>
      ref.read(sharedPreferencesProvider).getString(_key) ==
      const DateOnlyConverter().toJson(ref.watch(todayProvider));

  Future<void> hideToday() async {
    state = true;
    await ref
        .read(sharedPreferencesProvider)
        .setString(
          _key,
          const DateOnlyConverter().toJson(ref.read(todayProvider)),
        );
  }
}

/// The banner above the tab bar; nothing for Pro members, or once closed.
class AdBannerBar extends ConsumerWidget {
  const AdBannerBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(isProProvider) || ref.watch(bannerHiddenProvider)
      ? const SizedBox.shrink()
      : const _Banner();
}

class _Banner extends ConsumerStatefulWidget {
  const _Banner();

  @override
  ConsumerState<_Banner> createState() => _BannerState();
}

class _BannerState extends ConsumerState<_Banner> {
  LoadedBanner? _ad;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Another try after starting offline.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_ad == null) unawaited(_load());
      },
    );
    unawaited(_load());
  }

  Future<void> _load() async {
    final ad = await ref.read(adsProvider).loadBanner();
    if (!mounted || _ad != null) return ad?.dispose();
    setState(() => _ad = ad);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return ColoredBox(
      key: const Key('adBanner'),
      color: AppColors.bg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Its own row: AdMob forbids controls that touch the ad.
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const Key('adBannerClose'),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.close, size: 18),
              label: Text(l.adHideToday),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textMuted,
                minimumSize: const Size(48, 44),
              ),
              onPressed: ref.read(bannerHiddenProvider.notifier).hideToday,
            ),
          ),
          ad.view,
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}
