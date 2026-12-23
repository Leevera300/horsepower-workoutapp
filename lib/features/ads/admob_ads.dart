import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:horsepower/features/ads/ads.dart';
import 'package:material_ui/material_ui.dart';

// Google's public test ad units. Real ones, and the real app IDs in
// AndroidManifest.xml and Info.plist, need an AdMob account.
String get _rewardedUnit => defaultTargetPlatform == TargetPlatform.iOS
    ? 'ca-app-pub-3940256099942544/1712485313'
    : 'ca-app-pub-3940256099942544/5224354917';
String get _bannerUnit => defaultTargetPlatform == TargetPlatform.iOS
    ? 'ca-app-pub-3940256099942544/2934735716'
    : 'ca-app-pub-3940256099942544/6300978111';

/// Not personalised: that needs a consent form first.
const _request = AdRequest(nonPersonalizedAds: true);

/// Longer than this and the user believes the button is broken.
const _patience = Duration(seconds: 15);

/// Ads from Google AdMob.
class AdMobAds implements Ads {
  late final Future<void> _ready = MobileAds.instance.initialize();

  @override
  Future<AdResult> showRewarded(BuildContext context) async {
    final ad = await _loadRewarded();
    if (ad == null) return AdResult.unavailable;
    // Tickers stop on a covered page and on a hidden tab. An ad must not jump
    // up over whatever the user does now.
    if (!context.mounted || !TickerMode.valuesOf(context).enabled) {
      unawaited(ad.dispose());
      return AdResult.abandoned;
    }
    final done = Completer<AdResult>();
    var watched = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        unawaited(ad.dispose());
        done.complete(watched ? AdResult.watched : AdResult.closedEarly);
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        unawaited(ad.dispose());
        done.complete(AdResult.unavailable);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => watched = true);
    return await done.future;
  }

  Future<RewardedAd?> _loadRewarded() async {
    final loaded = Completer<RewardedAd?>();
    final timer = Timer(_patience, () {
      if (!loaded.isCompleted) loaded.complete(null);
    });
    // Not awaited: the timer covers a start-up that hangs as well.
    unawaited(
      _ready.then(
        (_) => RewardedAd.load(
          adUnitId: _rewardedUnit,
          request: _request,
          rewardedAdLoadCallback: RewardedAdLoadCallback(
            onAdLoaded: (ad) {
              // Too late: nobody is waiting for it any more.
              if (loaded.isCompleted) return unawaited(ad.dispose());
              loaded.complete(ad);
            },
            onAdFailedToLoad: (_) {
              if (!loaded.isCompleted) loaded.complete(null);
            },
          ),
        ),
      ),
    );
    final ad = await loaded.future;
    timer.cancel();
    return ad;
  }

  @override
  Future<LoadedBanner?> loadBanner() async {
    await _ready;
    final loaded = Completer<LoadedBanner?>();
    await BannerAd(
      size: AdSize.banner,
      adUnitId: _bannerUnit,
      request: _request,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          // It fires again whenever AdMob refreshes the banner.
          if (loaded.isCompleted) return;
          loaded.complete((
            view: SizedBox(
              width: AdSize.banner.width.toDouble(),
              height: AdSize.banner.height.toDouble(),
              child: AdWidget(ad: ad as BannerAd),
            ),
            dispose: () => unawaited(ad.dispose()),
          ));
        },
        onAdFailedToLoad: (ad, _) {
          // A failed refresh leaves the banner that is already showing.
          if (loaded.isCompleted) return;
          unawaited(ad.dispose());
          loaded.complete(null);
        },
      ),
    ).load();
    return await loaded.future;
  }
}
