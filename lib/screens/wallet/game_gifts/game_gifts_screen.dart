import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';

import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/app_toast.dart';
import '../../../services/pending_gift.dart';
import '../../../services/profile_service.dart';
import '../../../services/socket_service.dart';
import '../../../services/store_service.dart';
import '../../../services/wallet_service.dart';
import '../../../shared/arabic_digits.dart';
import '../../discover/store_detail/store_detail_screen.dart';
import '../rewards/free_product.dart';
import '../rewards/widgets/reward_display_utils.dart';
import '../gift_cards/gift_cards_screen.dart' show giftCardAppBar;
import '../gift_cards/widgets/gift_card_visual.dart' show GiftCardColors;
import 'widgets/game_gift_product_sheet.dart';
import 'widgets/game_gift_ticket.dart';

/// «الهدايا المجانية», drawn like the rewards page: a dark summary card, two tabs and one black ticket per gift.
///
///  - The ONLY place a whole free product appears: from a game, a reward, a loyalty card, a campaign or a partnership.
///    Everything else (points, cashback, vouchers, gift cards) has its own page.
///  - An unused product waits in «متاح» until the customer presses «استمتع»: its QR and code, and «أضف إلى السلة».
///  - Free products the store offers that the customer can take now follow in their own section (not counted). Ones
///    not earned yet are not shown. Used ones are in the history.
class GameGiftsScreen extends StatefulWidget {
  /// Replace the requests (tests).
  final Future<List<Map<String, dynamic>>> Function()? loader;
  final Future<ClaimOutcome> Function(String playId)? claimer;
  final Future<void> Function(GameGift gift)? openStore;

  /// The customer's rewards and the store's offered ones, for the free products among them (tests).
  final Future<({List<Map<String, dynamic>> mine, List<Map<String, dynamic>> offered, String? businessId})> Function()? rewardsLoader;
  final Future<Map<String, dynamic>?> Function(String rewardId)? enjoyer;
  final Future<bool> Function(BuildContext context, Map<String, dynamic> reward, String? businessId)? addToCart;

  const GameGiftsScreen({super.key, this.loader, this.claimer, this.openStore, this.rewardsLoader, this.enjoyer, this.addToCart});

  @override
  State<GameGiftsScreen> createState() => _GameGiftsScreenState();
}

class _GameGiftsScreenState extends State<GameGiftsScreen> {
  List<GameGift> _gifts = [];
  List<Map<String, dynamic>> _myRewards = []; // free-product rewards the customer holds
  List<Map<String, dynamic>> _offered = []; // free products of the store not held yet
  String? _offerStore;
  bool _loading = true;
  bool _showHistory = false;

  @override
  void initState() {
    super.initState();
    _load();
    if (widget.loader == null) {
      try {
        SocketService.connect();
        SocketService.socket.on('vouchers-change', _onChange);
        SocketService.socket.on('rewards-change', _onChange);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    if (widget.loader == null) {
      try {
        SocketService.socket.off('vouchers-change', _onChange);
        SocketService.socket.off('rewards-change', _onChange);
        SocketService.disconnect();
      } catch (_) {}
    }
    super.dispose();
  }

  void _onChange(dynamic _) {
    if (mounted) _load(quiet: true);
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet && mounted) setState(() => _loading = true);
    final rows = await (widget.loader ?? WalletService.gameGifts)();
    // with a test loader and no rewards loader there is nothing else to ask for
    final rewards = widget.rewardsLoader != null
        ? await widget.rewardsLoader!()
        : widget.loader != null
            ? (mine: <Map<String, dynamic>>[], offered: <Map<String, dynamic>>[], businessId: null)
            : await _loadRewards();
    if (!mounted) return;
    setState(() {
      _myRewards = rewards.mine.where(isFreeProductReward).toList();
      _offered = rewards.offered.where((r) => isFreeProductReward(r) && r['is_used'] != true && r['customer_status'] == null).toList();
      _offerStore = rewards.businessId;
      // free products only: vouchers, points and cashback live on their own pages
      _gifts = [for (final r in rows) GameGift(r)].where((g) => !g.lost && g.isProduct).toList();
      _loading = false;
    });
  }

  Future<({List<Map<String, dynamic>> mine, List<Map<String, dynamic>> offered, String? businessId})> _loadRewards() async {
    try {
      final mine = await WalletService.myEnjoyedRewards();
      final businessId = (await ProfileService.getProfile())?['business_id']?.toString();
      final offered = businessId == null || businessId.isEmpty ? <Map<String, dynamic>>[] : await WalletService.availableRewards(businessId);
      return (mine: mine, offered: offered, businessId: businessId);
    } catch (_) {
      return (mine: <Map<String, dynamic>>[], offered: <Map<String, dynamic>>[], businessId: null);
    }
  }

  bool _canTake(Map<String, dynamic> r) => r['is_eligible'] == true && r['is_available'] == true;

  GameGift _offerTicket(Map<String, dynamic> r) => GameGift({
        'id': 'offer:${r['id']}',
        'source': 'offer',
        'prize_type': 'free_product',
        'kind': 'product',
        'prize_name_ar': rewardDisplayName(r),
        'business_id': _offerStore,
        'business_name': r['business_name'],
        'locked': !_canTake(r),
        'hint': _canTake(r) ? '' : rewardTriggerLabel(r, AppLocalizations.of(context)),
      });

  /// Opts into the reward when that is still needed, then puts its product in the cart.
  Future<void> _takeReward(Map<String, dynamic> reward, {required bool enjoyFirst, String? businessId}) async {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    if (enjoyFirst) {
      final rewardId = '${reward['reward_id'] ?? reward['id']}';
      final result = await (widget.enjoyer ?? WalletService.enjoyReward)(rewardId);
      if (!mounted) return;
      if (result == null) {
        AppToast.show(context, isAr ? 'تعذّر استلام الهدية الآن' : 'Could not collect the gift right now');
        return;
      }
    }
    final add = widget.addToCart ?? (BuildContext c, Map<String, dynamic> r, String? b) => addFreeProductToCart(c, r, businessId: b);
    await add(context, reward, businessId);
    if (mounted) await _load(quiet: true);
  }

  String _d(int n) => Localizations.localeOf(context).languageCode == 'ar' ? toArabicDigits('$n') : '$n';

  Future<void> _enjoy(GameGift gift) async {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    if (gift.source == 'offer') {
      final offer = _offered.where((r) => 'offer:${r['id']}' == gift.id).firstOrNull;
      if (offer != null) await _takeReward(offer, enjoyFirst: true, businessId: _offerStore);
      return;
    }
    if (gift.source == 'reward') {
      final reward = _myRewards.where((r) => 'reward:${r['id']}' == gift.id).firstOrNull;
      if (reward == null) {
        AppToast.show(context, isAr ? 'تعذّر استلام الهدية الآن' : 'Could not collect the gift right now');
        return;
      }
      // still untouched: it is opted into when it goes to the cart, so its cashier code works until then
      Future<void> take() => _takeReward(reward, enjoyFirst: reward['status'] == 'granted');
      if (gift.code.isEmpty) return take();
      await showGameGiftProductSheet(context, gift: gift, onAddToCart: take);
      return;
    }
    var current = gift;
    if (gift.source == 'game' && !gift.claimed) {
      final outcome = await (widget.claimer ?? WalletService.claimGameGift)(gift.id);
      if (!mounted) return;
      if (outcome == ClaimOutcome.failed) {
        AppToast.show(context, isAr ? 'تعذّر استلام الهدية الآن' : 'Could not collect the gift right now');
        return;
      }
      await _load(quiet: true);
      if (!mounted) return;
      current = _gifts.firstWhere((g) => g.id == gift.id, orElse: () => gift);
    }
    await showGameGiftProductSheet(context, gift: current, onAddToCart: () => _addToCart(current));
  }

  /// The gift is a one-use voucher: the checkout of its store takes it, so the customer lands on the store to choose.
  Future<void> _addToCart(GameGift gift) async {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final id = gift.voucherId;
    if (id != null && id.isNotEmpty) PendingGift.set(id);
    if (widget.openStore != null) {
      await widget.openStore!(gift);
      return;
    }
    final nav = Navigator.of(context);
    try {
      final store = await StoreService.fetchById(gift.businessId);
      nav.push(MaterialPageRoute(builder: (_) => StoreDetailScreen(store: store)));
      if (mounted) AppToast.show(context, isAr ? 'اختار طلبك والهدية هتتطبق عليه' : 'Pick your order and the gift will apply to it');
    } catch (_) {
      if (mounted) AppToast.show(context, isAr ? 'تعذّر فتح المتجر الآن' : 'Could not open the store right now');
    }
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 12),
        child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: GiftCardColors.ink)),
      );

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final open = _gifts.where((g) => g.available).toList();
    final history = _gifts.where((g) => !g.available).toList();
    final history0 = history.where((g) => !g.locked).toList();
    final shown = _showHistory ? history0 : open;
    final offers = _showHistory ? <GameGift>[] : [for (final r in _offered) _offerTicket(r)];
    final ready = offers.where((g) => g.available).toList();

    return Scaffold(
      backgroundColor: GiftCardColors.page,
      appBar: giftCardAppBar(context, isAr ? 'الهدايا المجانية' : 'Free gifts'),
      body: _loading
          ? const SkeletonList(count: 5, leading: 56)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  _Hero(available: open.length, history: history0.length, label: (n) => _d(n)),
                  const SizedBox(height: 16),
                  _Tabs(showHistory: _showHistory, available: _d(open.length), history: _d(history0.length), onChanged: (v) => setState(() => _showHistory = v)),
                  const SizedBox(height: 14),
                  if (shown.isEmpty && ready.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 50),
                      child: Text(
                        _showHistory
                            ? (isAr ? 'لسه مفيش هدايا في السجل' : 'No gifts in the history yet')
                            : (isAr ? 'مفيش منتجات مجانية مستنياك دلوقتي. القسايم والنقاط والكاش باك هتلاقيها في صفحاتها' : 'No free products are waiting. Vouchers, points and cashback are on their own pages'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: GiftCardColors.muted, height: 1.5),
                      ),
                    ),
                  for (final g in shown) GameGiftTicket(gift: g, onEnjoy: g.available ? () => _enjoy(g) : null),
                  if (ready.isNotEmpty) _section(isAr ? 'متاحة ليك تاخدها' : 'Yours to take'),
                  for (final g in ready) GameGiftTicket(gift: g, onEnjoy: () => _enjoy(g)),
                ],
              ),
            ),
    );
  }
}

class _Hero extends StatelessWidget {
  final int available;
  final int history;
  final String Function(int) label;
  const _Hero({required this.available, required this.history, required this.label});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(color: GiftCardColors.ink, borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isAr ? 'هداياك المتاحة' : 'Your free gifts', style: const TextStyle(color: GiftCardColors.yellow, fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(isAr ? '${label(available)} هدية' : '$available gifts', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(
                  isAr ? 'استمتع بيها في طلبك الجاي · ${label(history)} في السجل' : 'Enjoy them on your next order · $history in the history',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Image.asset('assets/pics/gifts.png', width: 78, height: 78),
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  final bool showHistory;
  final String available;
  final String history;
  final ValueChanged<bool> onChanged;
  const _Tabs({required this.showHistory, required this.available, required this.history, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    Widget tab(String label, String count, bool active, bool value, Key key) => Expanded(
      child: GestureDetector(
        key: key,
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: active ? GiftCardColors.ink : Colors.transparent, borderRadius: BorderRadius.circular(10)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: active ? Colors.white : GiftCardColors.muted)),
              const SizedBox(width: 6),
              Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: active ? GiftCardColors.yellow : GiftCardColors.line, shape: BoxShape.circle),
                child: Text(count, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: GiftCardColors.ink)),
              ),
            ],
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: GiftCardColors.line)),
      child: Row(
        children: [
          tab(isAr ? 'متاح' : 'Available', available, !showHistory, false, const Key('gifts-tab-open')),
          tab(isAr ? 'السجل' : 'History', history, showHistory, true, const Key('gifts-tab-history')),
        ],
      ),
    );
  }
}
