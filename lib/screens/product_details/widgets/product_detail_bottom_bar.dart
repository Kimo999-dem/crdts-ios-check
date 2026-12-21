import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/product_service.dart';
import '../../../providers/cart_provider.dart';
import '../../../main_widgets/app_toast.dart';

class ProductDetailBottomBar extends StatefulWidget {
  final ProductItem product;
  final String businessId;
  final int? initialQuantity;

  const ProductDetailBottomBar({
    super.key,
    required this.product,
    required this.businessId,
    this.initialQuantity,
  });

  @override
  State<ProductDetailBottomBar> createState() => _ProductDetailBottomBarState();
}

class _ProductDetailBottomBarState extends State<ProductDetailBottomBar> {
  late int _qty;

  @override
  void initState() {
    super.initState();
    final cart = context
        .getInheritedWidgetOfExactType<CartProvider>()
        ?.notifier;
    if (cart != null) {
      // Only regular (paid) lines count here — a reward freebie of the same
      // product must not block adding it as a normal purchase.
      final existing = cart.productItems.where(
        (i) => i.product.id == widget.product.id && !i.isFreebie,
      );
      _qty = existing.isNotEmpty
          ? existing.first.quantity
          : (widget.initialQuantity ?? 1);
    } else {
      _qty = widget.initialQuantity ?? 1;
    }
  }

  bool get _outOfStock => widget.product.stockQuantity <= 0;

  void _addToBasket(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cart = CartProvider.of(context);
    final alreadyInCart = cart.productItems.any(
      (i) => i.product.id == widget.product.id && !i.isFreebie,
    );
    if (alreadyInCart) {
      cart.updateQuantity(widget.product.id, _qty);
    } else {
      final ok = cart.add(widget.product, _qty, widget.businessId);
      if (!ok) {
        AppToast.snack(
          context,
          SnackBar(
            content: Text(t.tr('cart_different_store')),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }
    AppToast.snack(
      context,
      SnackBar(
        content: Text(
          t.tr('product_added_toast').replaceAll('{count}', _qty.toString()),
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.divider)),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.inputBorder),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: !_outOfStock && _qty > 1
                      ? () => setState(() => _qty--)
                      : null,
                  icon: const Icon(Icons.remove, size: 18),
                  color: AppColors.textPrimary,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                SizedBox(
                  width: 34,
                  child: Text(
                    '$_qty',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: !_outOfStock && _qty < widget.product.stockQuantity
                      ? () => setState(() => _qty++)
                      : null,
                  icon: const Icon(Icons.add, size: 18),
                  color: AppColors.textPrimary,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _outOfStock ? null : () => _addToBasket(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.white,
                  disabledBackgroundColor: AppColors.grey400,
                  disabledForegroundColor: AppColors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.shopping_cart_outlined, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      t.tr('store_detail_add_to_basket'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
