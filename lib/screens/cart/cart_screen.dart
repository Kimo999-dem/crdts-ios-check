import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../main_widgets/step_strip.dart';
import '../../../providers/cart_provider.dart';
import '../../../services/event_service.dart';
import '../../../services/store_service.dart';
import '../../../services/wallet_service.dart';
import 'widgets/cart_item_tile.dart';
import 'widgets/cart_offer_tile.dart';
import 'widgets/cart_summary_bar.dart';
import 'widgets/cart_boost_banners.dart';
import 'widgets/cart_empty_state.dart';

/// السلة — بالتصميم الجديد: شريط الخطوات (السلة / التوصيل / الفاتورة)
/// + الكارت الأسود (اخترناه لك) + كروت المنتجات بالشكل الجديد
/// + كارت التوفير الكريمي + شريط الإجمالي.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  void initState() {
    super.initState();
    // A gift already used elsewhere must not stay in the cart.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) CartProvider.of(context).pruneSpentFreebies();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StepHeader(counter: '1 / 3', title: t.tr('cart_title')),
      body: ListenableBuilder(
        listenable: CartProvider.of(context),
        builder: (ctx, _) {
          final cart = CartProvider.of(ctx);
          if (cart.isEmpty) {
            return Column(
              children: [
                StepStrip(step: 0),
                const Expanded(child: CartEmptyState()),
              ],
            );
          }
          return _CartBody(cart: cart);
        },
      ),
    );
  }
}

// ===========================================================================
// جسم السلة: الكارت الأسود + المنتجات + البانرات + كارت التوفير + الملاحظة
// ===========================================================================
class _CartBody extends StatelessWidget {
  final CartService cart;

  const _CartBody({required this.cart});

  // Regular purchases first, then offers, then reward freebies in
  // their own distinct section.
  @override
  Widget build(BuildContext context) {
    final paidItems = cart.productItems.where((i) => !i.isFreebie).toList();
    final freeItems = cart.productItems.where((i) => i.isFreebie).toList();

    // اسم المتجر بتاع المنتجات — بيظهر في كروت الطلبات زي الموك أب.
    final Future<StoreItem?> storeFuture;
    if (cart.businessId != null) {
      storeFuture = () async {
        try {
          return await StoreService.fetchById(cart.businessId!);
        } catch (_) {
          return null;
        }
      }();
    } else {
      storeFuture = Future<StoreItem?>.value();
    }

    return FutureBuilder<StoreItem?>(
      future: storeFuture,
      initialData: null,
      builder: (ctx, snap) {
        final businessName = snap.data?.name ?? '';
        return Column(
          children: [
            Expanded(
              child: _CartListView(
                cart: cart,
                paidItems: paidItems,
                freeItems: freeItems,
                businessName: businessName,
              ),
            ),
            CartSummaryBar(),
          ],
        );
      },
    );
  }
}

// ===========================================================================
// الليستة: الكارت الأسود + المنتجات + البانرات + كارت التوفير + الملاحظة
// ===========================================================================
class _CartListView extends StatelessWidget {
  final CartService cart;
  final List<CartItem> paidItems;
  final List<CartItem> freeItems;
  final String businessName;

  const _CartListView({
    required this.cart,
    required this.paidItems,
    required this.freeItems,
    required this.businessName,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        const _HeroCard(),
        const SizedBox(height: 12),

        for (final item in paidItems) ...[
          CartItemTile(item: item, businessName: businessName),
          const SizedBox(height: 12),
        ],
        for (final entry in cart.offerEntries) ...[
          CartOfferTile(entry: entry, businessName: businessName),
          const SizedBox(height: 12),
        ],
        // a free product is the normal card with its «منتج مجاني» label, right after the paid ones
        for (final item in freeItems) ...[
          CartItemTile(item: item, businessName: businessName),
          const SizedBox(height: 12),
        ],

        // ---------- كارت "وفّرت كذا" — الفرق بين السعر الأصلي والمخفف ----------
        _SavingsCard(cart: cart),
        const SizedBox(height: 10),

        // بانر الفعاليات النشطة (لو المتجر عنده)
        _ActiveEventsBanner(
          businessId: cart.businessId,
          items: cart.productItems,
        ),

        // كارت التوفير الكريمي بالفلييرات الجديدة
        _CartRewardPreview(businessId: cart.businessId, items: cart.items),

        // «زوّد كذا وخد كذا»: rewards and partner deals still within reach
        CartBoostBanners(cart: cart, businessId: cart.businessId),

        const SizedBox(height: 4),

        // ---------- سطر كسب النقاط قبل الشريط السفلي ----------
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  t.tr('cart_cashback_note'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textHint,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.shopping_bag_outlined,
                size: 18,
                color: AppColors.textHint,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// الكارت الأسود — الشنطة والفلير + "اخترناه لك."
// ===========================================================================
class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.black,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // شلة المتجر — فوق شمال زي الموك أب
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.amber,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      t.tr('cart_hero_pill'),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.black,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  t.tr('cart_hero_title'),
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t.tr('cart_hero_subtitle'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.55,
                    color: AppColors.white54,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          // الشنطة والفلير
          Image.asset(
            'assets/pics/bag.png',
            width: 104,
            height: 104,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// كارت "وفّرت كذا" — بيتحسب من منتجات السلة نفسها:
// التوفير = (السعر الأصلي − السعر المخفف) × العدد،
// والسطر التاني = إجمالي السعر الأصلي زي الموك أب (72 / 180).
// ===========================================================================
class _SavingsCard extends StatelessWidget {
  final CartService cart;

  const _SavingsCard({required this.cart});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    double savings = 0;
    double originalTotal = 0;
    for (final i in cart.items) {
      // الهدايا (من المكافآت) مبتدخلش في حساب التوفير.
      if (i.isFreebie) continue;
      final unitSaving = i.product.price - i.product.discountedPrice;
      if (unitSaving > 0) {
        savings += unitSaving * i.quantity;
        originalTotal += i.product.price * i.quantity;
      }
    }
    if (savings <= 0) return const SizedBox.shrink();

    String fmt(double v) =>
        v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

    final title = isAr
        ? 'وفّرت ${fmt(savings)} ج.م في طلبك'
        : 'You saved ${fmt(savings)} EGP in your order';
    final subtitle = isAr
        ? 'السعر الأصلي: ${fmt(originalTotal)} ج.م'
        : 'Original price: ${fmt(originalTotal)} EGP';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.orangeLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // صورة الكوبون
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

// ===========================================================================
// كارت التوفير الكريمي + صورة القسيمة — يعرض مكافآت الطلب ده
// ===========================================================================
class _CartRewardPreview extends StatelessWidget {
  final String? businessId;
  final List<CartItem> items;

  const _CartRewardPreview({this.businessId, required this.items});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (businessId == null || items.isEmpty) return const SizedBox.shrink();

    return FutureBuilder<Map<String, dynamic>?>(
      future: WalletService.rewardPreview(
        businessId: businessId!,
        subtotal: items.fold(
          0.0,
          (s, i) => s + i.product.discountedPrice * i.quantity,
        ),
        items: items
            .map(
              (i) => <String, dynamic>{
                'product_id': i.product.id,
                'price': i.isFreebie ? 0 : i.product.discountedPrice,
                'original_price': i.product.price,
                'quantity': i.quantity,
                'is_freebie': i.isFreebie,
              },
            )
            .toList(),
        shippingFee: 0,
      ),
      builder: (ctx, snap) {
        final data = snap.data;
        if (data == null) return const SizedBox.shrink();
        final List<Map<String, dynamic>> rewardList;
        final raw = data['rewards'];
        if (raw is List) {
          rewardList = raw.cast<Map<String, dynamic>>();
        } else if (data['reward'] is Map) {
          rewardList = [Map<String, dynamic>.from(data['reward'])];
        } else {
          rewardList = [];
        }
        // Only show cards for rewards NOT yet enjoyed (newly available ones)
        if (rewardList.isEmpty) return const SizedBox.shrink();

        return Column(
          children: rewardList.map((r) {
            final rewardName = r['name']?.toString() ?? '';
            final businessName = r['business_name']?.toString() ?? '';
            final triggerType = r['trigger_type']?.toString();
            final enjoyed = r['enjoyed'] == true;
            // Bulk purchase rewards are earned on delivery — shown but not applied yet
            final pending = r['pending'] == true;

            // If the user already enjoyed the reward, don't show the trigger text
            String message;
            if (enjoyed) {
              message = rewardName;
              if (businessName.isNotEmpty) {
                message =
                    '${t.tr('cart_reward_from')} $businessName: $rewardName';
              }
            } else {
              String triggerText = '';
              if (triggerType == 'first_order' ||
                  triggerType == 'first_order_discount' ||
                  triggerType == 'instant_discount' ||
                  triggerType == 'registration') {
                triggerText = t.tr('rewards_trigger_first');
              } else if (triggerType == 'second_order') {
                triggerText = t.tr('rewards_trigger_second');
              } else if (triggerType == 'third_order') {
                triggerText = t.tr('rewards_trigger_third');
              } else if (triggerType == 'value_order') {
                triggerText = t.tr('rewards_trigger_value_order');
              } else if (triggerType == 'bulk_purchase') {
                triggerText = t.tr('rewards_trigger_bulk');
              } else {
                triggerText = t.tr('rewards_trigger_any');
              }
              if (businessName.isNotEmpty) {
                message =
                    '$triggerText ${t.tr('cart_reward_from')} $businessName ${t.tr('cart_reward_got')} $rewardName';
              } else {
                message = '$triggerText ${t.tr('cart_reward_got')} $rewardName';
              }
            }

            // What the customer actually earns («هتكسب خصم ٥٠ ج.م …»).
            final gain = _rewardGain(ctx, r);

            // السطر الصغير تحت العنوان
            String hint = '';
            if (pending) {
              hint = t.tr('reward_pending_on_delivery');
            } else if (!enjoyed) {
              hint = t.tr('cart_reward_enjoy_hint');
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.orangeLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          message,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (gain.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            gain,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                        if (hint.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            hint,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // صورة الكوبون
                  Image.asset(
                    'assets/pics/vouchers.png',
                    width: 42,
                    height: 42,
                    fit: BoxFit.contain,
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  /// The reward's value in words, from the preview entry — same rules as the
  /// invoice card: fixed amounts show the configured value, percentages the
  /// rate, cashback with «+», free product / shipping by name. A reward with a
  /// minimum purchase says so («… لما تشتري بـ٢٠٠ ج.م أو أكتر»).
  static String _rewardGain(BuildContext context, Map<String, dynamic> r) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    String fmt(double v) =>
        v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2);
    final egp = isAr ? 'ج.م' : 'EGP';
    final minPurchase = WalletService.toDouble(r['min_purchase']);

    final what = cartRewardWhat(context, r);
    if (what.isEmpty) return '';
    final cond = minPurchase > 0
        ? (isAr
              ? ' لما تشتري بـ${fmt(minPurchase)} $egp أو أكتر'
              : ' on orders of ${fmt(minPurchase)} $egp or more')
        : '';
    return isAr ? 'هتكسب $what$cond' : 'You earn $what$cond';
  }
}

// ===========================================================================
// بانر الفعاليات النشطة (بنفس المنطق القديم)
// ===========================================================================
class _ActiveEventsBanner extends StatelessWidget {
  final String? businessId;
  final List<CartItem> items;

  const _ActiveEventsBanner({this.businessId, this.items = const []});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (businessId == null) return const SizedBox.shrink();
    // Don't show events banner if cart contains a free item
    if (items.any((it) => it.product.price == 0)) {
      return const SizedBox.shrink();
    }

    return FutureBuilder<List<EventItem>>(
      future: EventService.fetchLive(businessId!),
      builder: (ctx, snap) {
        final events = snap.data;
        if (events == null || events.isEmpty) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.successGreen.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.successGreen.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.celebration_outlined,
                    color: AppColors.successGreen,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    t.tr('cart_events_title'),
                    style: const TextStyle(
                      color: AppColors.successGreen,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ...events.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(left: 28),
                  child: Row(
                    children: [
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.successGreen,
                            ),
                            children: [
                              TextSpan(text: '${e.title} — '),
                              TextSpan(
                                text: e.effectText(t),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
