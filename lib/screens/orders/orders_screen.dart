import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/orders_top_bar.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/order_service.dart';
import '../../../services/gift_card_store_service.dart';
import '../../../services/socket_service.dart';
import 'widgets/gift_card_order_card.dart';
import 'widgets/orders_filter_bar.dart';
import 'widgets/orders_new_widgets.dart';

class OrdersScreen extends StatefulWidget {
  final bool showBackButton;

  /// Switches the shell to its Discover tab — used by the promo banner so it
  /// never covers the bottom navigation bar.
  final VoidCallback? onGoToDiscover;

  const OrdersScreen({
    super.key,
    this.showBackButton = true,
    this.onGoToDiscover,
  });

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

/// Statuses that count as "still in progress" for the short filter chip.
const Set<String> _inProgressStatuses = {
  'pending',
  'approved',
  'preparing',
  'out_for_delivery',
  'on_the_way',
  'payment_pending',
};

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  List<CustomerOrderItem> _orders = [];
  List<GiftCardOrderItem> _giftOrders = [];
  bool _loading = true;
  String _statusFilter = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_loadIfTabChanged);
    _load();
    SocketService.connect();
    SocketService.socket.on('orders-change', _onEvent);
    SocketService.socket.on('order-status-updated', _onEvent);
    SocketService.socket.on('gift-cards-change', _onEvent);
  }

  @override
  void dispose() {
    SocketService.socket.off('orders-change', _onEvent);
    SocketService.socket.off('order-status-updated', _onEvent);
    SocketService.socket.off('gift-cards-change', _onEvent);
    SocketService.disconnect();
    _tabController.dispose();
    super.dispose();
  }

  /// Socket payloads are ignored; the screen just refetches.
  void _onEvent(dynamic _) => _load();

  void _loadIfTabChanged() {
    if (_tabController.indexIsChanging ||
        _tabController.animation?.value == _tabController.index) {
      // The promo banner and the body both key off the tab index, so a rebuild
      // is needed even when nothing has to be refetched.
      if (mounted) setState(() {});
      _load();
    }
  }

  /// Client-side half of the short filter: the server takes a single status,
  /// so "in progress" is resolved here.
  List<CustomerOrderItem> get _visibleOrders {
    if (_statusFilter != 'in_progress') return _orders;
    return _orders
        .where((o) => _inProgressStatuses.contains(o.status))
        .toList();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      if (_tabController.index == 0) {
        final orders = await OrderService.getMyOrders(
          status: _statusFilter.isEmpty ? null : _statusFilter,
        );
        if (mounted) setState(() => _orders = orders);
      } else {
        final g = await GiftCardStoreService.fetchMyOrders();
        if (mounted) setState(() => _giftOrders = g);
      }
    } catch (_) {
      // best-effort
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      backgroundColor: kPageBackground,
      body: SafeArea(
        // the bar floats over the page: content runs beneath it
        bottom: false,
        child: Column(
          children: [
            if (widget.showBackButton)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4, left: 8),
                  child: IconButton(
                    // Points the way back goes: forward in Arabic, back in
                    // English.
                    icon: Icon(
                      isAr ? Icons.arrow_forward : Icons.arrow_back,
                      color: AppColors.textPrimary,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            const OrdersTopBar(),
            const SizedBox(height: 14),
            // The promo sits above the store/gift switch and belongs to the
            // store tab only. AnimatedSize collapses it instead of it
            // vanishing the instant the gift tab is picked.
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child:
                  !_loading && _orders.isNotEmpty && _tabController.index == 0
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: OrdersPromoBanner(
                        onGoToDiscover: widget.onGoToDiscover,
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _GiftTabs(
                controller: _tabController,
                onTap: _load,
                storeLabel: t.tr('orders_tab_store'),
                giftLabel: t.tr('orders_tab_gift'),
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.05),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(_tabController.index),
                  child: _tabController.index == 0
                      ? _buildStoreOrders(t)
                      : _buildGiftOrders(t),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStoreOrders(AppLocalizations t) {
    final visible = _visibleOrders;

    return Column(
      children: [
        // Breathing room between the store/gift switch and the chips.
        const SizedBox(height: 22),
        OrdersFilterBar(
          selected: _statusFilter,
          onSelected: (v) {
            if (v == _statusFilter) return;
            setState(() => _statusFilter = v);
            _load();
          },
        ),
        const SizedBox(height: 4),
        Expanded(
          child: _loading
              ? const _OrderListSkeleton()
              : visible.isEmpty
              ? Center(
                  child: Text(
                    t.tr('orders_empty'),
                    style: const TextStyle(color: AppColors.textHint),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.paddingOf(context).bottom),
                    children: [
                      for (final group in _groupByDay(visible)) ...[
                        OrdersDayHeader(
                          date: group.date,
                          count: group.orders.length,
                        ),
                        for (final order in group.orders)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: StoreOrderCard(order: order),
                          ),
                      ],
                      const SizedBox(height: 6),
                      OrdersDiscoverStrip(
                        onGoToDiscover: widget.onGoToDiscover,
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildGiftOrders(AppLocalizations t) {
    return _loading
        ? const _OrderListSkeleton()
        : _giftOrders.isEmpty
        ? Center(
            child: Text(
              t.tr('gift_card_orders_empty'),
              style: const TextStyle(color: AppColors.textHint),
            ),
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + MediaQuery.paddingOf(context).bottom),
              itemCount: _giftOrders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => GiftCardOrderCard(order: _giftOrders[i]),
            ),
          );
  }

  static List<_DayGroup> _groupByDay(List<CustomerOrderItem> orders) {
    final groups = <_DayGroup>[];
    for (final o in orders) {
      final day = DateTime(
        o.createdAt.year,
        o.createdAt.month,
        o.createdAt.day,
      );
      if (groups.isNotEmpty && groups.last.date == day) {
        groups.last.orders.add(o);
      } else {
        groups.add(_DayGroup(day, [o]));
      }
    }
    return groups;
  }
}

class _DayGroup {
  final DateTime date;
  final List<CustomerOrderItem> orders;

  _DayGroup(this.date, this.orders);
}

/// Segmented control separating store orders from gift-card orders.
class _GiftTabs extends StatelessWidget {
  final TabController controller;
  final VoidCallback onTap;
  final String storeLabel;
  final String giftLabel;

  const _GiftTabs({
    required this.controller,
    required this.onTap,
    required this.storeLabel,
    required this.giftLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.grey200,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: _Segment(
                label: storeLabel,
                selected: controller.index == 0,
                onTap: () {
                  controller.animateTo(0);
                  onTap();
                },
              ),
            ),
            Expanded(
              child: _Segment(
                label: giftLabel,
                selected: controller.index == 1,
                onTap: () {
                  controller.animateTo(1);
                  onTap();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      // AnimatedContainer so the yellow pill slides between the two halves
      // instead of jumping.
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFE133) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _OrderListSkeleton extends StatelessWidget {
  const _OrderListSkeleton();

  @override
  Widget build(BuildContext context) {
    // An order card: the store's logo and name, the order line, then the total and its state.
    return Skeleton(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const SkeletonCard(
          child: SizedBox(
            height: 104,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  SkeletonCircle(size: 42),
                  SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [SkeletonLine(widthFactor: 0.55, height: 14), SizedBox(height: 7), SkeletonLine(widthFactor: 0.35, height: 11)])),
                  SkeletonBox(width: 70, height: 24, radius: 12),
                ]),
                Spacer(),
                Row(children: [Expanded(child: SkeletonLine(widthFactor: 0.4, height: 16)), SkeletonBox(width: 90, height: 30, radius: 10)]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
