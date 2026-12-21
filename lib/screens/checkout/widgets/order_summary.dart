import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../providers/cart_provider.dart';
import '../../../../config/api_config.dart';

/// ملخص الطلب — كارت أبيض فيه المنتجات (الصورة يمين) + صف الإجمالي
/// زي الموك أب. لو `bare = true` يرجع المحتوى بس من غير الكارت
/// (الفاتورة بتحطه جوه كارت واحد مع صفوف الإجمالي).
class OrderSummary extends StatelessWidget {
  final List<CartItem> productItems;
  final List<CartOfferEntry> offerEntries;
  final double subtotal;
  final bool bare;

  const OrderSummary({
    super.key,
    required this.productItems,
    this.offerEntries = const [],
    required this.subtotal,
    this.bare = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final items = productItems.map((i) => _productRow(i, t, isAr)).toList();
    final bundles = offerEntries.map((e) => _offerBundle(e, t)).toList();

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...items,
        ...bundles,
        if (productItems.isNotEmpty || offerEntries.isNotEmpty)
          const Divider(height: 14, color: AppColors.divider),
        Row(
          children: [
            Text(
              t.tr('cart_total'),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const Spacer(),
            Text(
              '${subtotal.toStringAsFixed(2)} ج.م',
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );

    if (bare) return content;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: content,
    );
  }

  Widget _productRow(CartItem item, AppLocalizations t, bool isAr) {
    final isFreebie = item.isFreebie;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // صورة المنتج — يمين زي الموك أب
              _ProductImage(item: item),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              height: 1.4,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (isFreebie) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successGreen.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              t.tr('reward_type_freebie'),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.successDark,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAr
                          ? 'الكمية: ${item.quantity}'
                          : 'Qty: ${item.quantity}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textHint,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // السعر المخفف برتقالي + القديم مشطوب — على الشمال
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    isFreebie
                        ? t.tr('reward_free')
                        : '${(item.product.discountedPrice * item.quantity).toStringAsFixed(2)} ج.م',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: isFreebie
                          ? AppColors.successGreen
                          : AppColors.accent,
                    ),
                  ),
                  if (!isFreebie && item.product.hasOffer)
                    Text(
                      '${(item.product.price * item.quantity).toStringAsFixed(2)} ج.م',
                      style: const TextStyle(
                        fontSize: 11,
                        decoration: TextDecoration.lineThrough,
                        color: AppColors.grey,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _offerBundle(CartOfferEntry entry, AppLocalizations t) {
    final total = entry.total;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.orangeLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  t.tr('cart_offer'),
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  entry.offer.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (entry.quantity > 1)
                Text(
                  '×${entry.quantity}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              const SizedBox(width: 6),
              Text(
                '${total.toStringAsFixed(2)} ج.م',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.accentDark,
                ),
              ),
            ],
          ),
          const Divider(height: 10, color: AppColors.divider),
          ...entry.products.map((p) {
            final line = p.discountedPrice * entry.quantity;
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    line.toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentDark,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// صورة المنتج 56×56 — يمين زي الموك أب.
class _ProductImage extends StatelessWidget {
  final CartItem item;

  const _ProductImage({required this.item});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 56,
        height: 56,
        color: AppColors.grey100,
        child: item.product.imageUrl != null
            ? Image.network(
                ApiConfig.assetUrl(item.product.imageUrl!),
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.image_outlined,
                  size: 22,
                  color: AppColors.grey,
                ),
              )
            : const Icon(Icons.image_outlined, size: 22, color: AppColors.grey),
      ),
    );
  }
}
