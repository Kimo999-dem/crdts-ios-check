import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/offer_service.dart';
import '../../../services/product_service.dart';
import '../../../providers/cart_provider.dart';
import 'widgets/offer_hero.dart';
import 'widgets/offer_info_card.dart';
import 'widgets/offer_product_tile.dart';
import '../../main_widgets/app_toast.dart';

class OfferDetailsScreen extends StatefulWidget {
  final OfferItem offer;
  final String businessId;
  final bool viewOnly;

  const OfferDetailsScreen({
    super.key,
    required this.offer,
    required this.businessId,
    this.viewOnly = false,
  });

  @override
  State<OfferDetailsScreen> createState() => _OfferDetailsScreenState();
}

class _OfferDetailsScreenState extends State<OfferDetailsScreen> {
  List<ProductItem> _products = [];
  final Set<String> _selected = {};
  // Opened from the cart: the products the cart holds for this offer, to tell whether the choice changed.
  Set<String>? _inCart;
  bool _loading = true;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  /// The products actually chosen for this offer — what goes into the cart.
  List<ProductItem> get _chosenProducts =>
      _products.where((p) => _selected.contains(p.id)).toList(growable: false);

  bool get _allSelected =>
      _products.isNotEmpty && _selected.length == _products.length;

  void _toggleProduct(String id) {
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  void _toggleAll() {
    setState(() {
      if (_allSelected) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(_products.map((p) => p.id));
      }
    });
  }

  Future<void> _loadProducts() async {
    try {
      final all = await ProductService.fetchProducts(widget.businessId);
      if (!mounted) return;
      if (widget.offer.productIds.isEmpty) {
        _products = [];
      } else {
        final ids = widget.offer.productIds.toSet();
        _products = all.where((p) => ids.contains(p.id)).toList();
        // An offer can hold several products; the customer picks which ones. Opened from the cart, the page shows
        // what the cart really holds (not every product ticked again).
        final entry = widget.viewOnly ? CartProvider.of(context).offerEntry(widget.offer.id) : null;
        final held = entry?.products.map((p) => p.id).where((id) => ids.contains(id)).toSet();
        if (held != null && held.isNotEmpty) {
          _inCart = held;
          _selected.addAll(held.where((id) => _products.any((p) => p.id == id)));
        } else {
          _selected.addAll(_products.map((p) => p.id));
        }
      }
    } catch (_) {
      // products are optional; ignore
    }
    if (mounted) setState(() => _loading = false);
  }

  bool get _choiceChanged =>
      _inCart != null && (_inCart!.length != _selected.length || !_inCart!.containsAll(_selected));

  /// Opened from the cart: saves the new choice of products onto the offer already there.
  void _updateCart() {
    final cart = CartProvider.of(context);
    final ok = cart.setOfferProducts(widget.offer.id, _chosenProducts);
    if (!ok) return;
    setState(() => _inCart = _selected.toSet());
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    AppToast.snack(
      context,
      SnackBar(
        content: Text(isAr ? 'اتحدّث العرض في السلة' : 'The offer in your cart was updated'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  /// Back to the cart: the page was opened from it, so going back beats stacking another cart on top.
  void _openCart() {
    if (widget.viewOnly && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushNamed('/cart');
    }
  }

  Future<void> _addToCart() async {
    if (_adding || widget.offer.usedUp) return;
    final chosen = _chosenProducts;
    if (chosen.isEmpty) return;
    setState(() => _adding = true);
    final cart = CartProvider.of(context);
    final ok = cart.addOffer(widget.offer, chosen, widget.businessId);
    if (!mounted) return;
    setState(() => _adding = false);

    final t = AppLocalizations.of(context);
    if (!ok) {
      AppToast.snack(
        context,
        SnackBar(
          content: Text(t.tr('offer_different_store')),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    AppToast.snack(
      context,
      SnackBar(
        content: Text(t.tr('offer_added_to_cart')),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: t.tr('offer_view_cart'),
          textColor: AppColors.white,
          onPressed: () => Navigator.of(context).pushNamed('/cart'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final offer = widget.offer;
    final hasProducts = offer.productIds.isNotEmpty;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      backgroundColor: kPageBackground,
      body: SafeArea(
        child: Column(
          children: [
            _appBar(t, isAr),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  OfferHero(offer: offer),
                  // Same pull-up as the product page: the first card rides over
                  // the artwork instead of sitting below it.
                  Transform.translate(
                    offset: const Offset(0, -28),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: OfferInfoCard(offer: offer),
                        ),
                        const SizedBox(height: 16),
                        if (hasProducts)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _productsHeader(t),
                                const SizedBox(height: 10),
                                if (_loading)
                                  const SkeletonSection(lines: 3)
                                else if (_products.isEmpty)
                                  Text(
                                    t.tr('offer_no_products'),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  )
                                else
                                  ..._products.map(
                                    (p) => Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      child: OfferProductTile(
                                        product: p,
                                        selected: _selected.contains(p.id),
                                        onToggle: () => _toggleProduct(p.id),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.backgroundLight,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.divider),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.tr('offer_general_title'),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    t.tr('offer_general_note'),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _bottomBar(t, hasProducts, isAr),
          ],
        ),
      ),
    );
  }

  Widget _appBar(AppLocalizations t, bool isAr) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Icon(
              isAr ? Icons.arrow_forward : Icons.arrow_back,
              color: AppColors.textPrimary,
              size: 22,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              t.tr('offer_details_title'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Heading plus the select-all toggle and the "3 of 5" counter.
  Widget _productsHeader(AppLocalizations t) {
    final chosen = _selected.length;
    final total = _products.length;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.tr('offer_included_products'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              if (total > 0) ...[
                const SizedBox(height: 3),
                Text(
                  t
                      .tr('offer_chosen_count')
                      .replaceAll('{chosen}', '$chosen')
                      .replaceAll('{total}', '$total'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (total > 0)
          GestureDetector(
            onTap: _toggleAll,
            child: Text(
              t.tr(_allSelected ? 'offer_clear_all' : 'offer_select_all'),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
          ),
      ],
    );
  }

  /// Bottom action bar, styled after the product page: an upward shadow and a
  /// black 52px button rather than an orange ElevatedButton.
  Widget _bottomBar(AppLocalizations t, bool hasProducts, bool isAr) {
    // Already used as many times as the store allows (e.g. once per customer): it can not be added again.
    if (hasProducts && !widget.viewOnly && widget.offer.usedUp) {
      return _barShell(
        child: Text(
          widget.offer.usedByMeUp
              ? (isAr ? 'تم استخدام العرض' : 'Offer already used')
              : (isAr ? 'العرض خلص' : 'This offer is used up'),
          key: const Key('offer-used-label'),
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textHint),
        ),
        enabled: false,
      );
    }

    if (hasProducts && _selected.isEmpty) {
      return _barShell(
        child: Text(
          t.tr('offer_pick_at_least_one'),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textHint,
          ),
        ),
        enabled: false,
      );
    }

    final changed = widget.viewOnly && _choiceChanged;
    final label = hasProducts
        ? (changed
              ? (isAr ? 'حدّث السلة' : 'Update cart')
              : widget.viewOnly
              ? t.tr('offer_view_cart')
              : t.tr('offer_add_to_cart'))
        : t.tr('offer_shop_now');

    return _barShell(
      enabled: !_adding,
      onTap: hasProducts
          ? (changed ? _updateCart : widget.viewOnly ? _openCart : _addToCart)
          : () => Navigator.of(context).pop(),
      child: _adding
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
    );
  }

  Widget _barShell({
    required Widget child,
    required bool enabled,
    VoidCallback? onTap,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: kPageBackground,
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          width: double.infinity,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled ? Colors.black : const Color(0xFFE5E7EB),
            borderRadius: BorderRadius.circular(12),
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: enabled ? Colors.white : AppColors.textHint,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
