import 'dart:async';

import 'package:horsepower/app/theme.dart';
import 'package:horsepower/features/ads/ads.dart';
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Placeholders that behave like ads, without a network or an account.
class SampleAds implements Ads {
  const SampleAds();

  @override
  Future<AdResult> showRewarded(BuildContext context) async {
    final watched = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _SampleVideo(),
    );
    return (watched ?? false) ? AdResult.watched : AdResult.closedEarly;
  }

  @override
  Future<LoadedBanner?> loadBanner() async =>
      (view: const _SampleBanner(), dispose: () {});
}

class _SampleBanner extends StatelessWidget {
  const _SampleBanner();

  @override
  Widget build(BuildContext context) => Container(
    width: 320,
    height: 50,
    alignment: Alignment.center,
    color: AppColors.panelRaised,
    child: Text(
      AppLocalizations.of(context).adSample,
      style: const TextStyle(color: AppColors.textMuted),
    ),
  );
}

class _SampleVideo extends StatefulWidget {
  const _SampleVideo();

  @override
  State<_SampleVideo> createState() => _SampleVideoState();
}

class _SampleVideoState extends State<_SampleVideo> {
  int _left = 5;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _left--);
      if (_left == 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Dialog.fullscreen(
      backgroundColor: AppColors.bg,
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                key: const Key('sampleAdClose'),
                icon: const Icon(Icons.close),
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Navigator.pop(context, _left == 0),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    l.adSample,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _left == 0 ? l.adSampleDone : l.adSampleLeft(_left),
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
