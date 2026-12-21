import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../main_widgets/bottom_nav_bar.dart';
import '../../services/store_service.dart';
import '../../services/socket_service.dart';
import '../../services/notification_store.dart';
import '../../config/token_storage.dart';
import '../auth/otp_verification_screen.dart';
import '../discover/discover_screen.dart';
import '../discover/store_detail/store_detail_screen.dart';
import '../home/home_screen.dart';
import '../orders/orders_screen.dart';
import '../profile/profile_screen.dart';
import '../wallet/wallet_screen.dart';
import '../../services/notification_service.dart';
import '../../services/referral_link_service.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  StoreItem? _storeDetail;
  bool _didInitTab = false;
  String? _userId;
  bool _gateOpen = false;

  /// Tabs visited after the first one, so the Android back button walks back
  /// through them instead of closing the app.
  final List<int> _tabHistory = [];

  @override
  void initState() {
    super.initState();
    _initVerificationGate();
    // a notification tapped while the app was closed opens now
    NotificationService.shellReady(true);
    // a referral link the user came through: open its product, claim it
    ReferralLinkService.shellReady(true);
  }

  Future<void> _initVerificationGate() async {
    _userId = await getUserId();
    // The store boots before login, so refresh the inbox once the signed-in
    // shell is mounted (a fresh login has no token at boot time).
    NotificationStore.instance.sync();
    SocketService.connect();
    SocketService.socket.on(
      'phone-verification-changed',
      _onVerificationChanged,
    );
  }

  void _onVerificationChanged(dynamic payload) {
    if (!mounted || _gateOpen) return;
    if (payload is Map && payload['userId']?.toString() == _userId) {
      final verified = payload['verified'] == true;
      // the phone just got confirmed: a waiting referral can be claimed now
      if (verified) ReferralLinkService.claimPending();
      if (!verified) {
        _gateOpen = true;
        Navigator.of(context)
            .push(
              MaterialPageRoute(
                builder: (_) => const OtpVerificationScreen(autoSend: true),
              ),
            )
            .then((_) {
              _gateOpen = false;
              ReferralLinkService.claimPending();
            });
      }
    }
  }

  @override
  void dispose() {
    NotificationService.shellReady(false);
    ReferralLinkService.shellReady(false);
    SocketService.socket.off(
      'phone-verification-changed',
      _onVerificationChanged,
    );
    SocketService.disconnect();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitTab) {
      _didInitTab = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map && args['tab'] is int) {
        _currentIndex = args['tab'] as int;
      }
    }
  }

  void _onStoreSelected(StoreItem store) {
    setState(() => _storeDetail = store);
  }

  /// Index of the Discover tab in the bottom navigation bar.
  static const int _discoverTab = 3;

  /// Hands the user to the Discover tab of this shell. Used by the home
  /// shortcuts so the bottom bar stays put instead of being covered by a
  /// pushed route.
  void _goToDiscover() {
    setState(() {
      _storeDetail = null;
      if (_currentIndex != _discoverTab) {
        _tabHistory.add(_currentIndex);
        _currentIndex = _discoverTab;
      }
    });
  }

  void _onTabTapped(int index) {
    setState(() {
      _storeDetail = null;
      if (index != _currentIndex) {
        _tabHistory.add(_currentIndex);
        _currentIndex = index;
      }
    });
  }

  /// The tabs and the store overlay all live inside one route, so the system
  /// back button would close the app straight from them. Walk the stack
  /// instead: overlay → previous tabs → home → close the app.
  void _onSystemBack() {
    if (_storeDetail != null) {
      setState(() => _storeDetail = null);
      return;
    }
    if (_tabHistory.isNotEmpty) {
      setState(() => _currentIndex = _tabHistory.removeLast());
      return;
    }
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      return;
    }
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _onSystemBack();
      },
      child: Scaffold(
        // The nav bar is a floating pill, so the strip it lives in must stay
        // transparent: without this the body stops above it and the row reads
        // as an opaque band hiding whatever scrolls under it.
        extendBody: true,
        body: Stack(
          children: [
            IndexedStack(
              index: _currentIndex,
              children: [
                HomeScreen(
                  onStoreSelected: _onStoreSelected,
                  onGoToDiscover: _goToDiscover,
                ),
                OrdersScreen(
                  showBackButton: false,
                  onGoToDiscover: _goToDiscover,
                ),
                const WalletScreen(),
                DiscoverScreen(onStoreSelected: _onStoreSelected),
                const ProfileScreen(),
              ],
            ),
            if (_storeDetail != null)
              Positioned.fill(
                child: StoreDetailScreen(
                  store: _storeDetail!,
                  onDismiss: () => setState(() => _storeDetail = null),
                ),
              ),
          ],
        ),
        bottomNavigationBar: BottomNavBar(
          activeIndex: _storeDetail != null ? null : _currentIndex,
          onTap: _onTabTapped,
        ),
      ),
    );
  }
}
