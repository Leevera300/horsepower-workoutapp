import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/features/ads/sample_ads.dart';
import 'package:material_ui/material_ui.dart';

enum AdResult {
  watched,
  closedEarly,
  unavailable,

  /// The user went elsewhere while it loaded.
  abandoned,
}

/// A loaded banner. Whoever loaded it disposes it.
typedef LoadedBanner = ({Widget view, VoidCallback dispose});

/// Where ads come from.
abstract interface class Ads {
  /// Shows a rewarded ad and completes once it is gone.
  Future<AdResult> showRewarded(BuildContext context);

  /// Null when there is none, for example offline.
  Future<LoadedBanner?> loadBanner();
}

/// Stand-in ads, except where `main` puts AdMob: its plugin runs on phones
/// only, not in the browser preview or in tests.
final adsProvider = Provider<Ads>((ref) => const SampleAds());
