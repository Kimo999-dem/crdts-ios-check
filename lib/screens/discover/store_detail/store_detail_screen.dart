import 'dart:async';
import 'package:crdts/main_widgets/skeleton.dart';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/favorite_stores.dart';
import '../../../services/store_service.dart';
import '../../../services/offer_service.dart';
import '../../../services/event_service.dart';
import '../../../services/store_reward_service.dart';
import '../../../services/product_service.dart';
import '../../../services/socket_service.dart';
import '../../product_details/product_detail_screen.dart';
import '../../../services/gift_card_store_service.dart';
import '../../../services/game_service.dart';
import '../../../shared/arabic_digits.dart';
import '../../../shared/business_labels.dart';
import 'widgets/offer_carousel.dart';
import 'widgets/product_section.dart';
import 'widgets/membership_section.dart';
import 'widgets/partner_deal_card.dart';
import 'widgets/store_design.dart';
import 'widgets/store_header.dart';
import 'widgets/store_tab_widgets.dart';
import 'widgets/store_contact_screen.dart';
import 'widgets/store_reviews_screen.dart';
import 'branches/branches_screen.dart';
import '../../offer_details/offer_details_screen.dart';
import '../../wallet/gift_cards/gift_card_details_screen.dart';
import '../../wallet/gift_cards/gift_card_purchase_screen.dart';
import '../../wallet/loyalty_cards/loyalty_pass_screen.dart';
import 'widgets/store_banners_carousel.dart';
import '../../../services/store_banner_service.dart';
import '../../games/games_screen.dart';
import '../../games/models/game.dart';
import 'widgets/games_popup_gate.dart';

class StoreDetailScreen extends StatefulWidget {
  final StoreItem store;
  final VoidCallback? onDismiss;

  const StoreDetailScreen({super.key, required this.store, this.onDismiss});

  @override
  State<StoreDetailScreen> createState() => _StoreDetailScreenState();
}

class _StoreDetailScreenState extends State<StoreDetailScreen> {
  List<OfferItem> _offers = [];
  List<EventItem> _events = [];
  List<StoreReward> _rewards = [];
  List<GiftCardTemplate> _giftCards = [];
  StoreStats _stats = StoreStats();
  List<ProductItem> _products = [];
  PointsSettingsItem? _pointsSettings;

  bool _rewardsLoading = true;
  bool _offersLoading = true;
  bool _giftCardsLoading = true;

  /// The store's gamification is live data: with active games the visitor is
  /// greeted by the games popup over the page once per entry — a revoked or
  /// not-yet-configured wizard means no popup at all.
  final GamesPopupGate _gamesPopup = GamesPopupGate();
  Timer? _gamesTimer;


  /// The tab in view: 0 products, 1 offers, 2 rewards, 3 gift cards.
  int _tab = 0;

  /// The dashboard's own product categories feed the chips of the products tab;
  /// the search feeds the same list.
  List<ProductCategoryItem> _productCategories = [];
  String? _catSlug;
  String _search = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    FavoriteStores.load();
    _loadProductCategories();
    _loadRewards();
    _loadOffers();
    _loadEvents();
    _loadGiftCards();
    _loadStats();
    _loadProducts();
    _loadGames();
    _recordVisit();
    SocketService.connect();
    SocketService.socket.on('store-visits-change', _onVisitsChange);
    SocketService.socket.on('product-categories-change', _onCategoriesChange);
    SocketService.socket.on('rewards-change', _onCatalogChange);
    SocketService.socket.on('offers-change', _onCatalogChange);
    SocketService.socket.on('gift-card-templates-change', _onCatalogChange);
  }

  @override
  void dispose() {
    _gamesTimer?.cancel();
    SocketService.socket.off('store-visits-change', _onVisitsChange);
    SocketService.socket.off('product-categories-change', _onCategoriesChange);
    SocketService.socket.off('rewards-change', _onCatalogChange);
    SocketService.socket.off('offers-change', _onCatalogChange);
    SocketService.socket.off('gift-card-templates-change', _onCatalogChange);
    SocketService.disconnect();
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Rewards, offers and gift cards are written in the dashboard and broadcast
  /// over the socket, so an open store page updates without a refresh.
  void _onCatalogChange(dynamic _) {
    _loadRewards();
    _loadOffers();
    _loadGiftCards();
    _loadProducts();
  }

  void _onCategoriesChange(dynamic payload) {
    final biz = payload is Map
        ? (payload['data'] is Map ? payload['data']['business_id'] : null)
        : null;
    if (biz != null && biz.toString() != widget.store.id) return;
    _loadProductCategories();
  }

  Future<void> _loadProductCategories() async {
    try {
      final cats = await ProductService.fetchCategories(widget.store.id);
      if (mounted) setState(() => _productCategories = cats);
    } catch (_) {}
  }

  void _onVisitsChange(dynamic payload) {
    if (payload is Map && payload['businessId'] == widget.store.id) {
      final v = payload['visits'];
      final visits = v is int
          ? v
          : int.tryParse(v?.toString() ?? '') ?? _stats.visits;
      if (mounted) {
        setState(() {
          _stats = StoreStats(
            points: _stats.points,
            visits: visits,
            cashback: _stats.cashback,
            isCustomer: _stats.isCustomer,
          );
        });
      }
    }
  }

  /// Ratings are public and cheap; showing the average on the store card is
  /// what makes approved reviews visible without opening the reviews page.

  Future<void> _recordVisit() async {
    final visits = await StoreRewardService.recordVisit(widget.store.id);
    if (visits > 0 && mounted) {
      setState(() {
        _stats = StoreStats(
          points: _stats.points,
          visits: visits,
          cashback: _stats.cashback,
          isCustomer: _stats.isCustomer,
        );
      });
    }
  }

  Future<void> _loadRewards() async {
    final r = await StoreRewardService.fetchByBusiness(widget.store.id);
    if (mounted) {
      setState(() {
        _rewards = r;
        _rewardsLoading = false;
      });
    }
  }

  Future<void> _loadOffers() async {
    try {
      final offers = await OfferService.fetchByBusiness(widget.store.id);
      if (mounted) {
        setState(() {
          _offers = offers;
          _offersLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _offersLoading = false);
    }
  }

  Future<void> _loadEvents() async {
    try {
      final events = await EventService.fetchActive(widget.store.id);
      if (mounted) setState(() => _events = events);
    } catch (_) {}
  }

  Future<void> _loadGiftCards() async {
    final cards = await GiftCardStoreService.fetchTemplates(widget.store.id);
    if (mounted) {
      setState(() {
        _giftCards = cards;
        _giftCardsLoading = false;
      });
    }
  }

  Future<void> _loadStats() async {
    final s = await StoreRewardService.fetchStats(widget.store.id);
    if (mounted) setState(() => _stats = s);
  }

  Future<void> _loadProducts() async {
    try {
      final results = await Future.wait([
        ProductService.fetchProducts(widget.store.id),
        ProductService.fetchPointsSettings(widget.store.id),
      ]);
      if (mounted) {
        setState(() {
          _products = results[0] as List<ProductItem>;
          _pointsSettings = results[1] as PointsSettingsItem?;
        });
      }
    } catch (_) {}
  }

  /// Active games greet the visitor: the popup floats over the page right
  /// away, exactly once per entry; X just closes it back onto the page.
  Future<void> _loadGames() async {
    try {
      final games = await GameService.fetchGames(widget.store.id);
      if (!mounted) return;
      _maybeAutoOpenGames(games);
    } catch (_) {
      // A failed fetch simply means no greeting this visit.
    }
  }

  /// Gives the customer time to look around first. If they have moved on to
  /// another page by then, it doesn't jump in front of them.
  void _maybeAutoOpenGames(List<GameItem> games) {
    final delay = _gamesPopup.delayFor(games);
    if (delay == null) return;
    _gamesPopup.markShown();
    _gamesTimer?.cancel();
    _gamesTimer = Timer(delay, () {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) _openGames();
    });
  }

  Future<void> _refresh() async {
    // A deliberate refresh re-arms the games greeting.
    _gamesTimer?.cancel();
    _gamesPopup.rearm();
    await Future.wait([
      _loadRewards(),
      _loadOffers(),
      _loadEvents(),
      _loadGiftCards(),
      _loadStats(),
      _loadProducts(),
      _loadProductCategories(),
      _loadGames(),
    ]);
  }

  void _openGiftCard(GiftCardTemplate g) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GiftCardDetailsScreen(
          template: g,
          isOwned: false,
          storeName: widget.store.name,
          storeLogo: widget.store.logoUrl,
          onBuy: (amount, price, gift) {
            if (amount <= 0) return;
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => GiftCardPurchaseScreen(
                  template: g,
                  amount: amount,
                  price: price,
                  gift: gift,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// A banner opens what the Banners tab linked it to: an offer, a product, a
  /// gift card or a reward. A banner with no link leaves the page as it is.
  void _openBanner(StoreBannerItem b) {
    switch (b.linkType) {
      case 'offer':
        final offer = _offers.where((o) => o.id == b.linkId).firstOrNull;
        if (offer != null) _openOffer(offer);
        break;
      case 'product':
        final product = _products.where((p) => p.id == b.linkId).firstOrNull;
        if (product != null) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProductDetailScreen(
                product: product,
                pointsSettings: _pointsSettings,
                businessId: widget.store.id,
              ),
            ),
          );
        }
        break;
      case 'gift_card':
        setState(() => _tab = 3);
        break;
      case 'reward':
        setState(() => _tab = 2);
        break;
    }
  }

  void _openOffer(OfferItem o) {
    final linked = o.productIds.isEmpty
        ? <ProductItem>[]
        : _products.where((p) => o.productIds.contains(p.id)).toList();
    if (linked.length == 1) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProductDetailScreen(
            product: linked.first,
            businessId: widget.store.id,
            pointsSettings: _pointsSettings,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            OfferDetailsScreen(offer: o, businessId: widget.store.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final store = widget.store;
    return Scaffold(
      backgroundColor: StoreDesign.page,
      body: Column(
        children: [
          _buildHeader(isAr),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              color: AppColors.accent,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 120),
                children: [
                  // 1. The banners: the merchant's pictures only (no card at all when there are none).
                  StoreBannersCarousel(
                    businessId: store.id,
                    onTapBanner: _openBanner,
                  ),
                  // 2. «اشتراكات المتجر / خطط العضوية».
                  MembershipSection(
                    businessId: store.id,
                    storeName: store.name,
                    storeLogo: store.logoUrl,
                  ),
                  // The games have no row on the page: they greet the visitor a few seconds after entering (see _loadGames).
                  // 3. «شراكات كريدتس»: only when the store has partnerships (each box carries its own gap below).
                  PartnerDealCard(
                    businessId: store.id,
                    storeName: store.name,
                    storeLogo: store.logoUrl,
                  ),
                  // 4. «تصفّح المتجر» and its four tabs.
                  Text(
                    isAr ? 'تصفّح المتجر' : 'Browse the store',
                    style: const TextStyle(
                      fontSize: 21,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: StoreDesign.ink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildTabBar(isAr),
                  const SizedBox(height: 12),
                  _buildTabContent(t, isAr),
                  const SizedBox(height: 22),
                  // 5. «عن المتجر».
                  Text(
                    isAr ? 'عن المتجر' : 'About the store',
                    style: const TextStyle(
                      fontSize: 17,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: StoreDesign.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  StoreAboutTiles(
                    branches: isAr ? 'الفروع' : 'Branches',
                    reviews: isAr ? 'التقييمات' : 'Reviews',
                    contact: isAr ? 'تواصل' : 'Contact',
                    onBranches: _openBranches,
                    onReviews: _openReviewsPage,
                    onContact: _openContactPage,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The white band the page opens with: logo, name and the share / favourite
  /// squares, then the points strip. It stays put while the page scrolls.
  Widget _buildHeader(bool isAr) {
    final store = widget.store;
    final kind = labelFor(
      kBusinessCategoryLabels,
      (store.subcategory ?? '').isNotEmpty ? store.subcategory : store.category,
      isAr,
    );
    final subtitle = [
      kind,
      isAr ? 'داخل المتجر' : 'In store',
    ].where((p) => p.isNotEmpty).join(' · ');
    return Container(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<Set<String>>(
                valueListenable: FavoriteStores.ids,
                builder: (_, ids, _) => StoreTopBar(
                  name: store.name,
                  subtitle: subtitle,
                  logoUrl: store.logoUrl,
                  favorite: ids.contains(store.id),
                  onBack: _dismiss,
                  onShare: _shareStore,
                  onFavorite: () => FavoriteStores.toggle(store.id),
                ),
              ),
              const SizedBox(height: 12),
              StorePointsStrip(
                points: _stats.points,
                visits: _stats.visits,
                onVisit: _openStoreLink,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _dismiss() {
    final dismiss = widget.onDismiss;
    if (dismiss != null) {
      dismiss();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  /// «زيارة المتجر» opens the loyalty-card scan screen: the customer scans the
  /// store's code there and the visit is stamped on their card.
  Future<void> _openStoreLink() async {
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const LoyaltyPassScreen()));
  }

  /// Games live in their own page (auto-fetches, socket-refreshes, plays and
  /// settles prizes); leaving it lands right back on the store, refreshed.
  Future<void> _openGames() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GamesScreen(
          businessId: widget.store.id,
          businessName: widget.store.name,
          businessLogo: widget.store.logoUrl,
          pointsBalance: _stats.points,
          onClose: () => Navigator.of(context).pop(),
        ),
      ),
    );
    if (mounted) _loadStats();
  }

  Future<void> _shareStore() async {
    final store = widget.store;
    final link = store.slug?.isNotEmpty == true
        ? 'https://crdts.app/store/${store.slug}'
        : 'https://crdts.app/store/${store.id}';
    final t = AppLocalizations.of(context);
    await SharePlus.instance.share(
      ShareParams(
        text: '${store.name}\n${t.tr('store_share_hint')}\n$link',
        subject: store.name,
      ),
    );
  }

  void _openContactPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StoreContactScreen(store: widget.store),
      ),
    );
  }

  void _openReviewsPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StoreReviewsScreen(store: widget.store),
      ),
    );
  }

  void _openBranches() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BranchesScreen(
          businessId: widget.store.id,
          storeName: widget.store.name,
        ),
      ),
    );
  }

  Widget _buildTabBar(bool isAr) {
    return StoreTabBar(
      selected: _tab,
      onSelect: (i) => setState(() {
        _tab = i;
        if (i != 0) _catSlug = null;
      }),
      tabs: [
        (
          label: isAr ? 'المنتجات' : 'Products',
          asset: 'assets/pics/bag.png',
        ),
        (label: isAr ? 'العروض' : 'Offers', asset: 'assets/pics/offers.png'),
        (
          label: isAr ? 'المكافآت' : 'Rewards',
          asset: 'assets/pics/rewards.png',
        ),
        (
          label: isAr ? 'كروت هدية' : 'Gift cards',
          asset: 'assets/pics/gifts.png',
        ),
      ],
    );
  }

  Widget _buildTabContent(AppLocalizations t, bool isAr) {
    switch (_tab) {
      case 1:
        return _offersTab(t, isAr);
      case 2:
        return _rewardsTab(t);
      case 3:
        return _giftCardsTab(t, isAr);
      default:
        return _productsTab(isAr);
    }
  }

  Widget _emptyState(IconData icon, String msg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 44,
              color: StoreDesign.muted.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 10),
            Text(
              msg,
              style: const TextStyle(fontSize: 13, color: StoreDesign.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loading() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 8),
    child: SkeletonSection(lines: 3),
  );

  /// Only what this customer can actually claim: not already taken, and their
  /// points balance at this store covers the requirement.
  List<StoreReward> get _claimableRewards => _rewards
      .where(
        (r) => _stats.isEligible(r) && !_stats.takenRewardIds.contains(r.id),
      )
      .toList(growable: false);

  // ---- المنتجات: search, category chips, the two-column grid ----

  Widget _productsTab(bool isAr) {
    final cats = _productCategories;
    final labels = [
      isAr ? 'الكل' : 'All',
      for (final c in cats)
        isAr && (c.nameAr?.isNotEmpty ?? false) ? c.nameAr! : c.name,
    ];
    final at = _catSlug == null
        ? 0
        : cats.indexWhere((c) => c.slug == _catSlug) + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StoreSearchField(
          controller: _searchCtrl,
          hint: isAr ? 'ابحث في المنتجات' : 'Search products',
          onChanged: (v) => setState(() => _search = v),
          onFilter: () => setState(() {
            _searchCtrl.clear();
            _search = '';
            _catSlug = null;
          }),
        ),
        if (cats.isNotEmpty) ...[
          const SizedBox(height: 12),
          StoreCategoryChips(
            labels: labels,
            selected: at < 0 ? 0 : at,
            allLabel: isAr ? 'كل التصنيفات' : 'All categories',
            onSelect: (i) => setState(
              () => _catSlug = i == 0 ? null : cats[i - 1].slug,
            ),
          ),
        ],
        const SizedBox(height: 12),
        ProductSection(
          businessId: widget.store.id,
          categorySlug: _catSlug,
          searchTerm: _search,
        ),
      ],
    );
  }

  // ---- العروض ----

  static const _monthsAr = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  static const _monthsEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  Widget _offersTab(AppLocalizations t, bool isAr) {
    if (_offersLoading) return _loading();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_events.isNotEmpty) ...[
          OfferCarousel(
            offers: const [],
            events: _events,
            businessId: widget.store.id,
          ),
          const SizedBox(height: 16),
        ],
        if (_offers.isEmpty && _events.isEmpty)
          _emptyState(Icons.local_offer_outlined, t.tr('store_offers_empty'))
        else
          for (final o in _offers) _offerTile(t, o, isAr),
      ],
    );
  }

  /// The offer card of the design: picture with the yellow discount tag, the
  /// scope line, the title, «الحد الأدنى … · حتى …» and the details link.
  Widget _offerTile(AppLocalizations t, OfferItem o, bool isAr) {
    final egp = t.tr('wallet_egp');
    final off = isAr ? 'خصم' : 'Off';
    final value = localizeNumber(context, o.discountValue.round());
    final badge = o.discountType == 'percentage'
        ? '$off $value${isAr ? '٪' : '%'}'
        : '$off $value $egp';
    final scope = o.productIds.isEmpty
        ? (isAr ? 'عرض عام على المتجر' : 'Store-wide offer')
        : (isAr ? 'عرض على منتجات مختارة' : 'Selected products');
    final end = o.endDate;
    final parts = <String>[
      if ((o.minPurchase ?? 0) > 0)
        '${isAr ? 'الحد الأدنى' : 'Min.'} ${localizeNumber(context, o.minPurchase!.round())} $egp',
      if (end != null)
        '${isAr ? 'حتى' : 'Until'} ${localizeNumber(context, end.day)} ${(isAr ? _monthsAr : _monthsEn)[end.month - 1]}',
    ];
    final meta = parts.isNotEmpty
        ? parts.join(' · ')
        : ((o.description ?? '').isNotEmpty
              ? o.description!
              : (isAr
                    ? 'يُطبق تلقائياً على كامل طلبك'
                    : 'Applied automatically to your order'));
    return StoreOfferTile(
      image: o.imageUrl,
      badge: badge,
      scope: scope,
      title: o.title,
      meta: meta,
      cta: isAr ? 'شوف تفاصيل العرض' : 'See offer details',
      onTap: () => _openOffer(o),
    );
  }

  // ---- المكافآت ----

  Widget _rewardsTab(AppLocalizations t) {
    if (_rewardsLoading) return _loading();
    final claimable = _claimableRewards;
    if (claimable.isEmpty) {
      return _emptyState(
        Icons.card_giftcard_outlined,
        _rewards.isEmpty
            ? t.tr('store_rewards_empty')
            : t.tr('store_rewards_none_for_you'),
      );
    }
    return Column(
      children: [
        for (final r in claimable)
          StoreRewardRow(
            title: r.name,
            subtitle: [
              _rewardTypeLabel(t, r.rewardType),
              if (const {'discount', 'cashback', 'points'}.contains(
                r.rewardType,
              ))
                _rewardValueText(t, r),
            ].join(' · '),
            onTap: () => _showRewardDetails(t, r),
          ),
      ],
    );
  }

  // ---- كروت هدية ----

  Widget _giftCardsTab(AppLocalizations t, bool isAr) {
    if (_giftCardsLoading) return _loading();
    if (_giftCards.isEmpty) {
      return _emptyState(Icons.redeem_outlined, t.tr('store_gift_cards_empty'));
    }
    final egp = t.tr('wallet_egp');
    return Column(
      children: [
        for (final g in _giftCards)
          StoreGiftTile(
            image: g.imageUrl,
            kind: isAr ? 'بطاقة هدية' : 'Gift card',
            title: g.name,
            hintLabel: isAr ? 'اختار قيمة البطاقة' : 'Pick the card value',
            valueText: g.presetAmounts.isNotEmpty
                ? '${g.presetAmounts.map((a) => localizeNumber(context, a.round())).join(isAr ? ' أو ' : ' / ')} $egp'
                : (g.allowCustomAmount
                      ? (isAr ? 'قيمة من اختيارك' : 'Any amount')
                      : (g.description ?? '')),
            cta: t.tr('gift_card_buy_now'),
            onTap: () => _openGiftCard(g),
          ),
      ],
    );
  }

  IconData _rewardIcon(String type) {
    switch (type) {
      case 'cashback':
        return Icons.account_balance_wallet_outlined;
      case 'discount':
        return Icons.confirmation_number_outlined;
      case 'freebie':
        return Icons.redeem_outlined;
      case 'voucher':
        return Icons.local_activity_outlined;
      default:
        return Icons.emoji_events_outlined;
    }
  }

  String _rewardTypeLabel(AppLocalizations t, String type) {
    switch (type) {
      case 'cashback':
        return t.tr('reward_type_cashback');
      case 'discount':
        return t.tr('reward_type_discount');
      case 'freebie':
        return t.tr('reward_type_freebie');
      case 'points':
        return t.tr('reward_type_points');
      default:
        return t.tr('reward_type_other');
    }
  }

  String _rewardValueText(AppLocalizations t, StoreReward r) {
    final egp = t.tr('wallet_egp');
    if (r.rewardType == 'discount') {
      return r.discountType == 'percentage'
          ? '${r.discountValue.toStringAsFixed(0)}%'
          : '${r.discountValue.toStringAsFixed(0)} $egp';
    }
    if (r.rewardType == 'cashback') {
      return '${r.discountValue.toStringAsFixed(0)} $egp';
    }
    if (r.rewardType == 'points') {
      return '${r.discountValue.toStringAsFixed(0)} ${t.tr('wallet_points_unit')}';
    }
    return t.tr('reward_type_other');
  }

  void _showRewardDetails(AppLocalizations t, StoreReward r) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _rewardIcon(r.rewardType),
                    color: AppColors.accent,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    r.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (r.description != null && r.description!.isNotEmpty)
              Text(
                r.description!,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            const SizedBox(height: 16),
            _detailRow(
              t.tr('reward_detail_type'),
              _rewardTypeLabel(t, r.rewardType),
            ),
            _detailRow(t.tr('reward_detail_value'), _rewardValueText(t, r)),
            if (r.pointsRequired > 0)
              _detailRow(
                t.tr('store_detail_points'),
                '${r.pointsRequired} ${t.tr('wallet_points_unit')}',
              ),
            if (r.minPurchase != null && r.minPurchase! > 0)
              _detailRow(
                t.tr('store_benefit_free_shipping_min'),
                '${r.minPurchase!.toStringAsFixed(0)} ${t.tr('wallet_egp')}',
              ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.textHint),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
