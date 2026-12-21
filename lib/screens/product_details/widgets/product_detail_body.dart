import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/product_service.dart';

class ProductDetailBody extends StatelessWidget {
  final ProductItem product;
  final PointsSettingsItem? pointsSettings;

  const ProductDetailBody({
    super.key,
    required this.product,
    this.pointsSettings,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final name = isAr && product.nameAr != null && product.nameAr!.isNotEmpty
        ? product.nameAr!
        : product.name;
    final priceStr = '${product.price.toStringAsFixed(2)} EGP';
    final discounted = product.discountedPrice;
    final showDiscount = product.hasOffer;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (showDiscount) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  margin: const EdgeInsetsDirectional.only(end: 8),
                  decoration: BoxDecoration(
                    color: AppColors.redDark,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '-${product.discountPercent}%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.white,
                    ),
                  ),
                ),
                Text(
                  priceStr,
                  style: const TextStyle(
                    fontSize: 15,
                    decoration: TextDecoration.lineThrough,
                    color: AppColors.grey,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                showDiscount
                    ? '${discounted.toStringAsFixed(2)} EGP'
                    : priceStr,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: showDiscount ? AppColors.red : AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                product.stockQuantity > 0 ? Icons.check_circle : Icons.cancel,
                size: 16,
                color: product.stockQuantity > 0
                    ? AppColors.success
                    : AppColors.error,
              ),
              const SizedBox(width: 6),
              Text(
                product.stockQuantity > 0
                    ? t
                          .tr('product_stock')
                          .replaceAll(
                            '{count}',
                            product.stockQuantity.toString(),
                          )
                    : t.tr('product_out_of_stock'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: product.stockQuantity > 0
                      ? AppColors.success
                      : AppColors.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 14),
          if (product.description != null && product.description!.isNotEmpty)
            Text(
              product.description!,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            )
          else
            Text(
              t.tr('product_detail_no_description'),
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textHint,
                fontStyle: FontStyle.italic,
              ),
            ),
        ],
      ),
    );
  }
}
