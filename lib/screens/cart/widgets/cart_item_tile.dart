import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../config/api_config.dart';
import '../../../providers/cart_provider.dart';
import '../../../services/product_service.dart';
import '../../../screens/product_details/product_detail_sheet.dart';
import 'cart_stepper.dart';

class CartItemTile extends StatelessWidget {
  final CartItem item;
  final String businessName;

  const CartItemTile({super.key, required this.item, this.businessName = ''});

  @override
  Widget build(BuildContext context) {
    final cart = CartProvider.of(context);
    final product = item.product;

    void openDetail() {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: AppColors.black54,
        builder: (_) => ProductDetailSheet(
          product: product,
          businessId: item.businessId,
          initialQuantity: item.quantity,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------- المتجر فوق يمين ----------
          _BusinessRow(name: businessName),
          const SizedBox(height: 10),

          // ---------- الاسم والسعر يمين + صورة المنتج شمال ----------
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: openDetail,
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          height: 1.45,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (item.isFreebie) ...[
                        const SizedBox(height: 6),
                        _FreeLabel(),
                      ],
                      const SizedBox(height: 8),
                      if (item.isFreebie)
                        Row(
                          children: [
                            const Text(
                              '0.00 ج.م',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.successGreen,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${product.price.toStringAsFixed(2)} ج.م',
                              style: const TextStyle(
                                fontSize: 12,
                                decoration: TextDecoration.lineThrough,
                                color: AppColors.grey,
                              ),
                            ),
                          ],
                        )
                      else if (product.hasOffer)
                        Row(
                          children: [
                            Text(
                              '${product.discountedPrice.toStringAsFixed(2)} ج.م',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.accent,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${product.price.toStringAsFixed(2)} ج.م',
                              style: const TextStyle(
                                fontSize: 12,
                                decoration: TextDecoration.lineThrough,
                                color: AppColors.grey,
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          '${product.price.toStringAsFixed(2)} ج.م',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.accent,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: openDetail,
                child: _ProductImage(product: product, redeemFallback: item.isFreebie),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ---------- العدّد في النص + السلة شمال ----------
          Row(
            children: [
              Expanded(
                child: Center(
                  child: item.isFreebie
                      ? Text(
                          '${item.quantity} ×',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textSecondary,
                          ),
                        )
                      : CartStepper(
                          quantity: item.quantity,
                          onChanged: (q) => cart.updateQuantity(product.id, q),
                        ),
                ),
              ),
              _TrashButton(
                onRemove: () => cart.remove(product.id, isFreebie: item.isFreebie),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The «منتج مجاني» label on a free product: the card itself is the normal one.
class _FreeLabel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      key: const Key('cart-free-label'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: AppColors.successGreen, borderRadius: BorderRadius.circular(8)),
      child: Text(
        isAr ? 'منتج مجاني' : 'Free product',
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.white),
      ),
    );
  }
}

/// صف المتجر: أيقونة + اسم المتجر — يمين.
class _BusinessRow extends StatelessWidget {
  final String name;

  const _BusinessRow({required this.name});

  @override
  Widget build(BuildContext context) {
    if (name.isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        const Icon(
          Icons.storefront_outlined,
          size: 14,
          color: AppColors.accent,
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

/// صورة المنتج 64×64 — على الشمال زي الموك أب.
class _ProductImage extends StatelessWidget {
  final ProductItem product;
  final bool redeemFallback;

  const _ProductImage({required this.product, this.redeemFallback = false});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 64,
        height: 64,
        color: AppColors.grey100,
        child: product.imageUrl != null
            ? Image.network(
                ApiConfig.assetUrl(product.imageUrl!),
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(
                  redeemFallback ? Icons.redeem : Icons.image_outlined,
                  size: 26,
                  color: redeemFallback
                      ? AppColors.successGreen
                      : AppColors.grey,
                ),
              )
            : Icon(
                redeemFallback ? Icons.redeem : Icons.image_outlined,
                size: 26,
                color: redeemFallback ? AppColors.successGreen : AppColors.grey,
              ),
      ),
    );
  }
}

/// زرار الحذف — مربع أحمر فاتح زي الموك أب.
class _TrashButton extends StatelessWidget {
  final VoidCallback onRemove;

  const _TrashButton({required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return GestureDetector(
      onTap: onRemove,
      behavior: HitTestBehavior.opaque,
      // Long-press tooltip only: a tap-mode Tooltip wins the gesture arena
      // and swallowed the tap, so the item was never removed.
      child: Tooltip(
        message: t.tr('cart_remove'),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.delete_outline,
            size: 19,
            color: AppColors.error,
          ),
        ),
      ),
    );
  }
}
