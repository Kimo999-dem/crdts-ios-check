import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:flutter/scheduler.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/product_service.dart';
import '../../../../shared/arabic_digits.dart';
import '../../../../services/socket_service.dart';
import '../../../product_details/product_detail_screen.dart';
import 'store_design.dart';

/// The products tab grid (Figma «المنتجات»): two white cards per row, each with
/// the picture, the name, a one-line description, and under a hairline the
/// price with a small dark «+» that opens the product to add it to the cart.
///
/// The category chips and the search live in the store page above; this grid
/// follows [categorySlug] and [searchTerm].
class ProductSection extends StatefulWidget {
  final String businessId;
  final String? categorySlug;
  final String searchTerm;

  /// Caps how many products the section draws.
  final int? maxItems;

  const ProductSection({
    super.key,
    required this.businessId,
    this.categorySlug,
    this.searchTerm = '',
    this.maxItems,
  });

  @override
  State<ProductSection> createState() => _ProductSectionState();
}

class _ProductSectionState extends State<ProductSection> {
  List<ProductItem> _products = [];
  PointsSettingsItem? _pointsSettings;
  bool _loading = true;

  void _onChange(_) => _load();

  @override
  void initState() {
    super.initState();
    SocketService.connect();
    SocketService.socket.on('offers-change', _onChange);
    SocketService.socket.on('products-change', _onChange);
    SchedulerBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    SocketService.socket.off('offers-change', _onChange);
    SocketService.socket.off('products-change', _onChange);
    SocketService.disconnect();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        ProductService.fetchProducts(widget.businessId),
        ProductService.fetchPointsSettings(widget.businessId),
      ]);
      if (mounted) {
        setState(() {
          _products = results[0] as List<ProductItem>;
          _pointsSettings = results[1] as PointsSettingsItem?;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<ProductItem> get _filteredProducts {
    final slug = widget.categorySlug;
    final q = widget.searchTerm.trim().toLowerCase();
    return _products.where((p) {
      if (slug != null && slug.isNotEmpty && p.categorySlug != slug) {
        return false;
      }
      if (q.isNotEmpty &&
          !p.name.toLowerCase().contains(q) &&
          !(p.nameAr ?? '').toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  void _openSheet(ProductItem product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(
          product: product,
          pointsSettings: _pointsSettings,
          businessId: widget.businessId,
        ),
      ),
    );
  }

  static const double _cardHeight = 184;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (_loading) return _skeleton();
    final all = _filteredProducts;
    final products = widget.maxItems != null
        ? all.take(widget.maxItems!).toList()
        : all;
    if (products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Text(
            t.tr('discover_no_stores'),
            style: const TextStyle(color: StoreDesign.muted),
          ),
        ),
      );
    }
    return GridView.builder(
      key: const Key('store-products-grid'),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: products.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: _cardHeight,
      ),
      itemBuilder: (_, i) => _card(products[i], t),
    );
  }

  Widget _skeleton() {
    // A product card: its picture, name and price.
    Widget box() => SizedBox(
      height: _cardHeight,
      child: const SkeletonCard(
        padding: EdgeInsets.all(8),
        radius: 14,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: SkeletonBox(height: double.infinity, radius: 10)),
            SizedBox(height: 8),
            SkeletonLine(widthFactor: 0.8, height: 12),
            SizedBox(height: 6),
            SkeletonLine(widthFactor: 0.4, height: 11),
          ],
        ),
      ),
    );
    return Skeleton(
      child: Column(
      children: [
        for (var i = 0; i < 2; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(child: box()),
                const SizedBox(width: 12),
                Expanded(child: box()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(ProductItem product, AppLocalizations t) {
    final egp = t.tr('wallet_egp');
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final name = isAr && (product.nameAr?.isNotEmpty ?? false)
        ? product.nameAr!
        : product.name;
    final price = product.hasOffer ? product.discountedPrice : product.price;
    final pct = product.maxPointsDiscountPercent ?? 0;
    final showPoints = product.allowPointsPurchase && pct > 0;
    final desc = (product.description ?? '').trim();

    return GestureDetector(
      onTap: () => _openSheet(product),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
        decoration: StoreDesign.card(radius: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 86,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    StoreDesign.picture(
                      product.imageUrl,
                      fallback: Icons.fastfood_outlined,
                    ),
                    if (product.allowReferral)
                      PositionedDirectional(
                        top: 5,
                        end: 5,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.share_outlined,
                            size: 13,
                            color: StoreDesign.ink,
                          ),
                        ),
                      ),
                    if (showPoints)
                      PositionedDirectional(
                        bottom: 4,
                        start: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: StoreDesign.yellow,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isAr
                                ? '${localizeNumber(context, pct)}٪ بالنقاط'
                                : '$pct% with points',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: StoreDesign.ink,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: StoreDesign.ink,
                ),
              ),
            ),
            if (desc.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 1, 4, 0),
                child: Text(
                  desc,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    height: 1.3,
                    color: StoreDesign.muted,
                  ),
                ),
              ),
            const Spacer(),
            Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              color: StoreDesign.line,
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${localizeNumber(context, price.round())} $egp',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: StoreDesign.ink,
                      ),
                    ),
                  ),
                  GestureDetector(
                    key: Key('product-add-${product.id}'),
                    onTap: () => _openSheet(product),
                    child: Container(
                      width: 30,
                      height: 25,
                      decoration: BoxDecoration(
                        color: StoreDesign.ink,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.add, size: 16, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
