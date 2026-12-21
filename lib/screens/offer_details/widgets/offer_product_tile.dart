import 'package:flutter/material.dart';
import '../../../../config/api_config.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/product_service.dart';

class OfferProductTile extends StatelessWidget {
  final ProductItem product;

  /// Null renders a plain tile (the cart). When set the tile becomes a
  /// multi-select row for an offer that carries several products.
  final bool? selected;
  final VoidCallback? onToggle;

  const OfferProductTile({
    super.key,
    required this.product,
    this.selected,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final discounted = product.hasOffer;
    final pickable = onToggle != null;
    final isOn = selected ?? false;

    return GestureDetector(
      onTap: onToggle,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isOn && pickable
              ? AppColors.accent.withValues(alpha: 0.06)
              : AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isOn && pickable ? AppColors.accent : AppColors.divider,
            width: isOn && pickable ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            if (pickable) ...[
              Checkbox(
                value: isOn,
                onChanged: (_) => onToggle!(),
                activeColor: AppColors.accent,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              const SizedBox(width: 4),
            ],
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                  ? Image.network(
                      ApiConfig.assetUrl(product.imageUrl!),
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _ph(),
                    )
                  : _ph(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.nameAr ?? product.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  if (discounted) ...[
                    Text(
                      '${product.price.toStringAsFixed(2)} EGP',
                      style: const TextStyle(
                        fontSize: 12,
                        decoration: TextDecoration.lineThrough,
                        color: AppColors.textHint,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${product.discountedPrice.toStringAsFixed(2)} EGP',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.success,
                      ),
                    ),
                  ] else ...[
                    Text(
                      '${product.price.toStringAsFixed(2)} EGP',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (discounted)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${product.discountPercent}%',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.success,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _ph() => Container(
    width: 56,
    height: 56,
    color: AppColors.divider,
    child: const Icon(Icons.image, color: AppColors.textHint),
  );
}
