import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import '../../main_widgets/app_header.dart';
import '../../main_widgets/themes/themes.dart';
import '../../services/profile_service.dart';
import '../../services/wallet_service.dart';
import '../../services/socket_service.dart';
import '../../services/store_service.dart';
import '../notifications/notifications_screen.dart';
import 'widgets/home_balance_card.dart';
import 'widgets/explore_grid.dart';
import 'widgets/promo_banners.dart';
import 'widgets/redeem_code_card.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<StoreItem>? onStoreSelected;

  /// Switches the shell to the Discover tab instead of pushing a route, so
  /// the bottom navigation bar stays visible and highlights Discover.
  final VoidCallback? onGoToDiscover;

  const HomeScreen({super.key, this.onStoreSelected, this.onGoToDiscover});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _profile;
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _tiers = [];
  bool _loading = true;

  static const List<String> _walletEvents = [
    'points-updated',
    'vouchers-change',
    'gift-cards-change',
    'rewards-change',
    'cashback-change',
    'customer-subscription-updated',
    'orders-change',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadWallet();
    SocketService.connect();
    for (final ev in _walletEvents) {
      SocketService.socket.on(ev, _onWalletChange);
    }
  }

  @override
  void dispose() {
    for (final ev in _walletEvents) {
      SocketService.socket.off(ev, _onWalletChange);
    }
    SocketService.disconnect();
    super.dispose();
  }

  void _onWalletChange(dynamic _) {
    if (mounted) _loadWallet();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await ProfileService.getProfile();
      if (!mounted) return;
      if (data == null) {
        Navigator.of(context).pushReplacementNamed('/auth');
        return;
      }
      setState(() {
        _profile = data;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadWallet() async {
    try {
      final results = await Future.wait([
        WalletService.summary(),
        WalletService.loyaltyTiers(),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as Map<String, dynamic>;
        _tiers = results[1] as List<Map<String, dynamic>>;
      });
    } catch (_) {}
  }

  Future<void> _refresh() async {
    await Future.wait([_loadProfile(), _loadWallet()]);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: SkeletonHome(),
      );
    }
    final p = _profile ?? {};
    final userName = p['name'] as String? ?? '';

    return Scaffold(
      backgroundColor: kPageBackground,
      body: SafeArea(
        // the bar floats over the page: content runs beneath it
        bottom: false,
        child: Column(
          children: [
            // Header stays put while the content scrolls under it.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: AppHeader(
                userName: userName,
                onProfileTap: () => Navigator.pushNamed(context, '/profile'),
                onNotificationTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
                onCartTap: () => Navigator.of(context).pushNamed('/cart'),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                color: AppColors.accent,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(top: 20, bottom: 24 + MediaQuery.paddingOf(context).bottom),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The code a store's checkout is waiting for (shows only while one is alive).
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: RedeemCodeCard(),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: HomeBalanceCard(
                          summary: _summary,
                          tiers: _tiers,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: ExploreGrid(
                          onStoreSelected: widget.onStoreSelected,
                          onGoToDiscover: widget.onGoToDiscover,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: PromoBanners(
                          onStoreSelected: widget.onStoreSelected,
                          onGoToDiscover: widget.onGoToDiscover,
                        ),
                      ),
                    ],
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
