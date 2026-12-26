import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/theme.dart';
import 'package:horsepower/data/pro_membership.dart';
import 'package:horsepower/features/ads/ads.dart';
import 'package:horsepower/features/home/home_screen.dart' show keepAll;
import 'package:horsepower/l10n/app_localizations.dart';
import 'package:horsepower/shared/neon_button.dart';
import 'package:horsepower/shared/panel_card.dart';
import 'package:horsepower/shared/report_failure.dart';
import 'package:material_ui/material_ui.dart';

/// Offers [amount] medals for an ad, or at once to Pro members.
class AdRewardCard extends ConsumerStatefulWidget {
  const AdRewardCard({
    required this.title,
    required this.body,
    required this.amount,
    required this.claim,
    super.key,
  });

  final String title;
  final String body;

  /// Zero when there is nothing left to claim today.
  final int amount;

  /// Pays out and returns the medals added.
  final Future<int> Function() claim;

  @override
  ConsumerState<AdRewardCard> createState() => _AdRewardCardState();
}

class _AdRewardCardState extends ConsumerState<AdRewardCard>
    with AutomaticKeepAliveClientMixin {
  bool _busy = false;

  /// Scrolled out of a list, the card still waits for its ad.
  @override
  bool get wantKeepAlive => _busy;

  void _setBusy(bool busy) {
    setState(() => _busy = busy);
    updateKeepAlive();
  }

  Future<void> _get() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Taken now: the card may be gone when the ad ends, the reward is not.
    final claim = widget.claim;
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    _setBusy(true);
    try {
      final result = ref.read(isProProvider)
          ? AdResult.watched
          : await ref.read(adsProvider).showRewarded(context);
      switch (result) {
        case AdResult.watched:
          final added = await claim();
          say(added > 0 ? l.adRewardAdded(added) : l.adRewardNoneLeft);
        case AdResult.closedEarly:
          say(l.adClosedEarly);
        case AdResult.unavailable:
          say(l.adUnavailable);
        case AdResult.abandoned:
          break;
      }
    } on Object catch (e, stack) {
      reportFailure(e, stack, messenger, l.actionFailed);
    } finally {
      if (mounted) _setBusy(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l = AppLocalizations.of(context);
    final ko = Localizations.localeOf(context).languageCode == 'ko';
    final pro = ref.watch(isProProvider);
    final left = widget.amount > 0;
    return PanelCard(
      icon: Icons.card_giftcard,
      title: widget.title,
      accent: AppColors.medalGold,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ko ? keepAll(widget.body) : widget.body,
            style: const TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          NeonButton(
            icon: !left
                ? Icons.check
                : pro
                ? Icons.stars
                : Icons.play_circle_outline,
            label: !left
                ? l.adRewardNoneLeft
                : _busy
                ? l.adLoading
                : pro
                ? l.adRewardGet(widget.amount)
                : l.adRewardWatch(widget.amount),
            onPressed: left && !_busy ? _get : null,
          ),
        ],
      ),
    );
  }
}
