import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/store_service.dart';
import '../../discover/discover_screen.dart';
import '../../wallet/gift_cards/gift_cards_screen.dart';
import '../../wallet/vouchers/vouchers_screen.dart';
import '../../wallet/cashback/cashback_screen.dart';
import '../../wallet/points/points_screen.dart';
import '../../wallet/rewards/rewards_screen.dart';

/// Fixed tile metrics for the home explore grid.
const double kTileRadius = 16;

/// Height reserved for the two-line label, so one-line and two-line labels
/// start at the same y inside a tile.
const double kLabelBoxHeight = 28;

/// Wallet destinations shown as a 3-across grid under the points card.
///
/// Tiles are laid out in the order they read in Arabic — the first item lands
/// on the right of the first row, and the grid mirrors for English.
class ExploreGrid extends StatelessWidget {
  final ValueChanged<StoreItem>? onStoreSelected;

  /// Switch the shell to its Discover tab instead of pushing a route, so the
  /// bottom navigation bar stays visible.
  final VoidCallback? onGoToDiscover;

  const ExploreGrid({super.key, this.onStoreSelected, this.onGoToDiscover});

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  void _openOffers(BuildContext context) {
    final goToTab = onGoToDiscover;
    if (goToTab != null) {
      goToTab();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DiscoverScreen(
          onStoreSelected: (store) {
            Navigator.of(context).pop();
            onStoreSelected?.call(store);
          },
        ),
      ),
    );
  }

  List<_ExploreItem> _items(BuildContext context) {
    final t = AppLocalizations.of(context);
    return [
      _ExploreItem(
        asset: 'assets/pics/gifts.png',
        label: t.tr('home_explore_gift_cards'),
        onTap: () => _push(context, const GiftCardsScreen()),
      ),
      _ExploreItem(
        asset: 'assets/pics/offers.png',
        label: t.tr('home_explore_offers'),
        onTap: () => _openOffers(context),
      ),
      _ExploreItem(
        asset: 'assets/pics/rewards.png',
        label: t.tr('home_explore_rewards'),
        onTap: () => _push(context, const RewardsWalletScreen()),
      ),
      _ExploreItem(
        asset: 'assets/pics/vouchers.png',
        label: t.tr('home_explore_vouchers'),
        onTap: () => _push(context, const VouchersScreen()),
      ),
      _ExploreItem(
        asset: 'assets/pics/cashback.png',
        label: t.tr('home_explore_cashback'),
        onTap: () => _push(context, const CashbackScreen()),
      ),
      _ExploreItem(
        asset: 'assets/pics/points.png',
        label: t.tr('home_explore_points'),
        onTap: () => _push(context, const PointsScreen()),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final items = _items(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.tr('home_explore'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        // GridView so the tiles size themselves from the screen width and
        // fill the row on any device. childAspectRatio is width/height, so a
        // value below 1 makes each tile taller than it is wide.
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.18,
          ),
          itemCount: items.length,
          itemBuilder: (_, i) => _ExploreTile(item: items[i]),
        ),
      ],
    );
  }
}

class _ExploreTile extends StatelessWidget {
  final _ExploreItem item;

  const _ExploreTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: item.onTap,
      child: Container(
        padding: const EdgeInsets.only(top: 6, bottom: 3, left: 4, right: 4),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(kTileRadius),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              item.asset,
              width: 44,
              height: 44,
              filterQuality: FilterQuality.high,
            ),
            const SizedBox(height: 2),
            // Fixed label box so every tile's text starts on the same line,
            // whether the label fits one line or wraps to two.
            SizedBox(
              height: kLabelBoxHeight,
              child: Align(
                alignment: Alignment.topCenter,
                child: Text(
                  item.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExploreItem {
  final String asset;
  final String label;
  final VoidCallback onTap;

  const _ExploreItem({
    required this.asset,
    required this.label,
    required this.onTap,
  });
}
