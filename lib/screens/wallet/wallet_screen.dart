import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../../main_widgets/app_header.dart';
import '../../main_widgets/themes/themes.dart';
import '../../services/profile_service.dart';
import '../../services/socket_service.dart';
import '../../services/wallet_service.dart';
import '../../utils/number_format.dart';
import '../notifications/notifications_screen.dart';
import 'cashback/cashback_screen.dart';
import 'game_gifts/game_gifts_screen.dart';
import 'gift_cards/gift_cards_screen.dart';
import 'loyalty_cards/loyalty_cards_screen.dart';
import 'loyalty_tiers/loyalty_tiers_screen.dart';
import 'network/network_screen.dart';
import '../../services/network_service.dart';
import 'points/points_screen.dart';
import 'rewards/rewards_screen.dart';
import 'referrals/referrals_screen.dart';
import 'vouchers/vouchers_screen.dart';
import 'widgets/store_balance_sheet.dart';
import 'widgets/wallet_balance_card.dart';
import 'widgets/wallet_tile_card.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  Map<String, dynamic>? _profile;
  Map<String, dynamic> _summary = {};
  int _networkBalance = 0;
  bool _loading = true;

  /// Every socket event that can change any wallet figure. Refetching the
  /// whole summary on each keeps every tile live.
  static const List<String> _walletEvents = [
    'vouchers-change',
    'points-updated',
    'order-status-updated',
    'orders-change',
    'games-change',
    'notifications-change',
    'gift-cards-change',
    'cashback-change',
    'rewards-change',
    'referrals-change',
    'customer-subscription-updated',
    'network-change',
  ];

  @override
  void initState() {
    super.initState();
    _load();
    SocketService.connect();
    for (final ev in _walletEvents) {
      SocketService.socket.on(ev, _onWalletChange);
    }
  }

  void _onWalletChange(dynamic _) {
    if (mounted) _load();
  }

  @override
  void dispose() {
    for (final ev in _walletEvents) {
      SocketService.socket.off(ev, _onWalletChange);
    }
    SocketService.disconnect();
    super.dispose();
  }

  Future<void> _load() async {
    // The two calls are independent. getProfile() throws on any non-200/404
    // and on a 15s timeout, and it used to run first inside the same try, so a
    // single failing profile request left _summary empty and every tile on the
    // page rendered 0. Fetch both independently and let each fail on its own.
    final profileFuture = ProfileService.getProfile().catchError((_) => null);
    final summaryFuture = WalletService.summary();
    final networkFuture = NetworkWalletService.wallet();

    final data = await profileFuture;
    final summary = await summaryFuture;
    final network = await networkFuture;

    if (!mounted) return;
    setState(() {
      _profile = data;
      // gift_cards / gift_cards_owned from the summary is the number of cards
      // this customer actually owns, which is what the tile should count.
      // It used to be overwritten with the count of buyable templates, which
      // is a different thing entirely (and reads 0 for any store whose
      // templates are not flagged public). The tile and the card list it opens
      // have to agree, and home_balance_card already used the owned count.
      _summary = summary;
      if (network != null) _networkBalance = network.balance;
      _loading = false;
    });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    // the tiles say what the page just showed, even if no live event arrived
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context).tr;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    if (_loading) {
      return const Scaffold(
        backgroundColor: kPageBackground,
        body: SafeArea(child: SkeletonList(count: 5, leading: 46, roundLeading: true, header: true)),
      );
    }

    final totalPoints = WalletService.toInt(
      _summary['points'] ?? _profile?['points_balance'] ?? 0,
    );
    final cashback = WalletService.toDouble(
      _summary['cashback'] ?? _profile?['cashback_balance'] ?? 0,
    );
    final rewards = WalletService.toInt(_summary['rewards']);

    final tiles = <_WalletTile>[
      _WalletTile(
        asset: 'assets/pics/coin.png',
        label: tr('wallet_points'),
        value: formatCompactNumber(totalPoints.toString(), isArabic: isArabic),
        onTap: () => _open(const PointsScreen()),
      ),
      _WalletTile(
        asset: 'assets/pics/cashback.png',
        label: tr('wallet_cashback'),
        value:
            '${formatCompactNumber(cashback.toStringAsFixed(2), isArabic: isArabic)} ${tr('wallet_egp')}',
        onTap: () => _open(const CashbackScreen()),
      ),
      _WalletTile(
        asset: 'assets/pics/vouchers.png',
        label: tr('wallet_vouchers'),
        value: formatCompactNumber(
          WalletService.toInt(_summary['vouchers']).toString(),
          isArabic: isArabic,
        ),
        onTap: () => _open(const VouchersScreen()),
      ),
      _WalletTile(
        asset: 'assets/pics/gifts.png',
        label: tr('wallet_gift_cards'),
        value: formatCompactNumber(
          WalletService.toInt(_summary['gift_cards']).toString(),
          isArabic: isArabic,
        ),
        onTap: () => _open(const GiftCardsScreen()),
      ),
      _WalletTile(
        asset: 'assets/pics/rewards.png',
        label: tr('wallet_rewards'),
        value: formatCompactNumber(rewards.toString(), isArabic: isArabic),
        onTap: () => _open(const RewardsWalletScreen()),
      ),
      _WalletTile(
        asset: 'assets/pics/discover2.png',
        label: tr('wallet_loyalty_levels'),
        value: formatCompactNumber(
          WalletService.toInt(_summary['tiers']).toString(),
          isArabic: isArabic,
        ),
        onTap: () => _open(const LoyaltyTiersScreen()),
      ),
      // Last one spans the full row width.
      _WalletTile(
        asset: 'assets/pics/points.png',
        label: tr('wallet_free_gifts'),
        value: formatCompactNumber(
          WalletService.toInt(_summary['game_gifts']).toString(),
          isArabic: isArabic,
        ),
        onTap: () => _open(const GameGiftsScreen()),
        fullWidth: true,
      ),
      _WalletTile(
        asset: 'assets/pics/ehalat.png',
        label: tr('wallet_referrals'),
        value: formatCompactNumber(
          WalletService.toInt(_summary['referrals']).toString(),
          isArabic: isArabic,
        ),
        onTap: () => _open(const ReferralsScreen()),
      ),
      // the last row: loyalty stamp cards and the platform-wide Crdts Network balance, side by side like every tile
      _WalletTile(
        asset: 'assets/pics/stars.png',
        label: tr('wallet_loyalty_cards'),
        value: formatCompactNumber(
          WalletService.toInt(_summary['loyalty_cards']).toString(),
          isArabic: isArabic,
        ),
        onTap: () => _open(const LoyaltyCardsScreen()),
      ),
      _WalletTile(
        asset: 'assets/pics/crdts_netword.svg',
        label: tr('wallet_crdts_network'),
        value: formatCompactNumber(_networkBalance.toString(), isArabic: isArabic),
        onTap: () => _open(const NetworkScreen()),
      ),
    ];

    return Scaffold(
      backgroundColor: kPageBackground,
      body: SafeArea(
        // the bar floats over the page: content runs beneath it
        bottom: false,
        child: Column(
          children: [
            // The header no longer insets itself — every screen supplies the
            // page padding, like home and discover do.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AppHeader(
                userName: _profile?['name'] as String? ?? '',
                onProfileTap: () => Navigator.of(context).pushNamed('/profile'),
                onNotificationTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
                onCartTap: () => Navigator.of(context).pushNamed('/cart'),
              ),
            ),
            // Breathing room under the app bar.
            const SizedBox(height: 10),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.paddingOf(context).bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WalletBalanceCard(
                      rewards: rewards,
                      vouchers: WalletService.toInt(_summary['vouchers']),
                      giftCards: WalletService.toInt(_summary['gift_cards']),
                      onUseBalance: () => showStoreBalanceSheet(context),
                    ),

                    // Only meaningful when the customer has rewards.
                    if (rewards > 0) ...[
                      const SizedBox(height: 14),
                      WalletRewardsStrip(rewards: rewards),
                    ],

                    const SizedBox(height: 20),
                    Text(
                      tr('wallet_all_benefits'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Column(
                      children: [
                        // All tiles in one uniform grid — same width and height
                        // for every tile, including "free gifts" and "referrals".
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          // no padding of its own: a shrink-wrapped grid otherwise takes the bottom inset (the nav bar) as padding, a big gap above the loyalty row
                          padding: EdgeInsets.zero,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 1.45,
                              ),
                          itemCount: tiles.length,
                          itemBuilder: (context, index) {
                            final tile = tiles[index];
                            return WalletTileCard(
                              asset: tile.asset,
                              label: tile.label,
                              value: tile.value,
                              onTap: tile.onTap,
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletTile {
  final String asset;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool fullWidth;

  const _WalletTile({
    required this.asset,
    required this.label,
    required this.value,
    this.onTap,
    this.fullWidth = false,
  });
}
