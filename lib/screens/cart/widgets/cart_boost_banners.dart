import 'package:flutter/material.dart';

import '../../../config/api_config.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../providers/cart_provider.dart';
import '../../../services/partner_deal_service.dart';
import '../../../services/partner_scope.dart';
import '../../../services/wallet_service.dart';
import '../../../shared/arabic_digits.dart';

/// What a reward is worth, in words («خصم ٢٠٪», «كاش باك ٥٠ ج.م», «منتج مجاني»). Empty when the entry says nothing useful.
String cartRewardWhat(BuildContext context, Map<String, dynamic> r) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  String fmt(double v) => v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2);
  final egp = isAr ? 'ج.م' : 'EGP';
  final type = '${r['discount_type'] ?? ''}';
  final value = WalletService.toDouble(r['discount_value']);
  final discount = WalletService.toDouble(r['discount']);
  final cashback = WalletService.toDouble(r['cashback']);
  if (type == 'free_product' ||
      type == 'buy_x_get_y' ||
      r['reward_type'] == 'freebie') {
    return isAr ? 'منتج مجاني' : 'a free product';
  }
  if (r['free_shipping'] == true) return isAr ? 'توصيل مجاني' : 'free delivery';
  if (type == 'percentage')
    return isAr ? 'خصم ${fmt(value)}٪' : '${fmt(value)}% off';
  if (type == 'cashback_percentage')
    return isAr ? 'كاش باك ${fmt(value)}٪' : '${fmt(value)}% cashback';
  if (type == 'cashback_fixed' || (cashback > 0 && discount <= 0)) {
    final a = value > 0 ? value : cashback;
    return isAr ? 'كاش باك ${fmt(a)} $egp' : '${fmt(a)} $egp cashback';
  }
  final a = value > 0 ? value : discount;
  if (a <= 0) return '';
  return isAr ? 'خصم ${fmt(a)} $egp' : '${fmt(a)} $egp off';
}

/// One encouragement to buy a little more, drawn from what the cart is missing.
class CartBoost {
  final Key key;
  final String title;
  final String subtitle;

  /// 0..1: how close the cart already is.
  final double progress;
  final String? logoUrl;
  final bool reached;
  const CartBoost({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.progress,
    this.logoUrl,
    this.reached = false,
  });
}

/// The cart's «زوّد كذا وخد كذا» banners: one per reward still out of reach (the server tries every minimum above the
/// cart) and one per live partner deal of this store, with the partner's logo. There is no maximum: several banners
/// scroll sideways. They refresh whenever the cart changes.
class CartBoostBanners extends StatefulWidget {
  final CartService cart;
  final String? businessId;

  /// Replace the requests (tests).
  final Future<Map<String, dynamic>?> Function(
    String businessId,
    double subtotal,
    List<Map<String, dynamic>> items,
  )?
  previewLoader;
  final Future<List<PartnerDeal>> Function(String businessId)? dealsLoader;

  const CartBoostBanners({
    super.key,
    required this.cart,
    required this.businessId,
    this.previewLoader,
    this.dealsLoader,
  });

  @override
  State<CartBoostBanners> createState() => _CartBoostBannersState();
}

class _Data {
  final List<Map<String, dynamic>> upcoming;
  final List<PartnerDeal> deals;
  const _Data(this.upcoming, this.deals);
}

class _CartBoostBannersState extends State<CartBoostBanners> {
  String _signature = '';
  Future<_Data>? _future;

  List<Map<String, dynamic>> get _lines => [
    for (final i in widget.cart.items)
      <String, dynamic>{
        'product_id': i.product.id,
        'price': i.isFreebie ? 0 : i.product.discountedPrice,
        'original_price': i.product.price,
        'quantity': i.quantity,
        'is_freebie': i.isFreebie,
      },
  ];

  double get _subtotal => widget.cart.items.fold(
    0.0,
    (s, i) => s + (i.isFreebie ? 0 : i.product.discountedPrice * i.quantity),
  );

  String _sig() =>
      '${widget.businessId}|${widget.cart.items.map((i) => '${i.product.id}x${i.quantity}${i.isFreebie ? 'f' : ''}').join(',')}';

  Future<_Data> _load() async {
    final id = widget.businessId;
    if (id == null) return const _Data([], []);
    final results = await Future.wait<Object?>([
      (widget.previewLoader ??
          (b, s, l) => WalletService.rewardPreview(
            businessId: b,
            subtotal: s,
            items: l,
          ))(id, _subtotal, _lines),
      (widget.dealsLoader ?? PartnerDealService.fetchForStore)(id),
    ]);
    final preview = results[0] as Map<String, dynamic>?;
    final raw = preview?['upcoming'];
    final upcoming = raw is List
        ? [
            for (final e in raw)
              if (e is Map) Map<String, dynamic>.from(e),
          ]
        : <Map<String, dynamic>>[];
    upcoming.sort(
      (a, b) => WalletService.toDouble(
        a['missing'],
      ).compareTo(WalletService.toDouble(b['missing'])),
    );
    // A deal whose per-customer limit this customer already reached gives no more rewards: no promise for it.
    final deals = (results[1] as List<PartnerDeal>)
        .where((d) => !d.usedHere && !d.limitReached)
        .toList();
    return _Data(upcoming, deals);
  }

  @override
  void initState() {
    super.initState();
    _signature = _sig();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant CartBoostBanners old) {
    super.didUpdateWidget(old);
    final s = _sig();
    if (s != _signature) {
      _signature = s;
      _future = _load();
    }
  }

  String _d(BuildContext c, String s) =>
      Localizations.localeOf(c).languageCode == 'ar' ? toArabicDigits(s) : s;

  List<CartBoost> _boosts(BuildContext context, _Data data) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final egp = isAr ? 'ج.م' : 'EGP';
    String fmt(double v) =>
        _d(context, v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2));
    final out = <CartBoost>[];

    for (final r in data.upcoming) {
      final what = cartRewardWhat(context, r);
      if (what.isEmpty) continue;
      final missing = WalletService.toDouble(r['missing']);
      final need = WalletService.toDouble(r['min_purchase']);
      out.add(
        CartBoost(
          key: Key('cart-boost-reward-${r['id']}'),
          title: _d(
            context,
            isAr
                ? 'زوّد ${fmt(missing)} $egp وخد $what'
                : 'Add ${fmt(missing)} $egp more and get $what',
          ),
          subtitle: '${r['name'] ?? ''}'.trim(),
          progress: need > 0 ? ((need - missing) / need).clamp(0.0, 1.0) : 0,
        ),
      );
    }

    for (final d in data.deals) {
      final covered = dealBuyAmount(d, widget.cart);
      final min = d.terms.min;
      final missing = min - covered;
      final reward = d.terms.reward(isAr);
      final target = d.scope.reward.isNotEmpty
          ? d.scope.reward.join(isAr ? '، ' : ', ')
          : (isAr ? 'منتجات ${d.partnerName}' : '${d.partnerName} products');
      final onProducts = d.scope.buyAll
          ? ''
          : (isAr ? ' من المنتجات المحددة' : ' of the chosen products');
      final reached = missing <= 0;
      out.add(
        CartBoost(
          key: Key('cart-boost-deal-${d.campaignId}'),
          title: _d(
            context,
            reached
                ? (isAr
                      ? 'هتاخد $reward على $target بعد تسليم طلبك'
                      : 'You will get $reward on $target once your order arrives')
                : (isAr
                      ? 'زوّد ${fmt(missing)} $egp$onProducts وهتاخد $reward على $target'
                      : 'Add ${fmt(missing)} $egp$onProducts more and get $reward on $target'),
          ),
          subtitle: isAr
              ? 'شراكة مع ${d.partnerName}'
              : 'In partnership with ${d.partnerName}',
          progress: min > 0 ? (covered / min).clamp(0.0, 1.0) : 1,
          logoUrl: d.partnerLogo,
          reached: reached,
        ),
      );
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.businessId == null) return const SizedBox.shrink();
    return FutureBuilder<_Data>(
      future: _future,
      builder: (ctx, snap) {
        final data = snap.data;
        if (data == null) return const SizedBox.shrink();
        final boosts = _boosts(ctx, data);
        if (boosts.isEmpty) return const SizedBox.shrink();
        final width = MediaQuery.of(ctx).size.width;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: boosts.length == 1
              ? _BoostCard(boost: boosts.first)
              : SizedBox(
                  height:
                      136, // room for a three-line title, the partner line and the bar
                  child: ListView.separated(
                    key: const Key('cart-boost-list'),
                    scrollDirection: Axis.horizontal,
                    itemCount: boosts.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => SizedBox(
                      width: width * 0.82,
                      child: _BoostCard(boost: boosts[i], fill: true),
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _BoostCard extends StatelessWidget {
  final CartBoost boost;
  final bool fill;
  const _BoostCard({required this.boost, this.fill = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: boost.key,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.orangeLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  boost.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
                if (boost.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    boost.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: boost.progress,
                    minHeight: 6,
                    backgroundColor: Colors.white,
                    color: boost.reached
                        ? AppColors.successGreen
                        : AppColors.accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (boost.logoUrl != null && boost.logoUrl!.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                key: const Key('cart-boost-logo'),
                width: 46,
                height: 46,
                color: Colors.white,
                child: Image.network(
                  ApiConfig.assetUrl(boost.logoUrl!),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.handshake_outlined,
                    color: AppColors.accent,
                  ),
                ),
              ),
            )
          else
            Image.asset(
              'assets/pics/vouchers.png',
              width: 42,
              height: 42,
              fit: BoxFit.contain,
            ),
        ],
      ),
    );
  }
}
