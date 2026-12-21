import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../config/api_config.dart';
import '../../../providers/cart_provider.dart';
import '../../../services/offer_service.dart';
import '../../offer_details/offer_details_screen.dart';
import 'cart_stepper.dart';

class CartOfferTile extends StatelessWidget {
  final CartOfferEntry entry;
  final String businessName;

  const CartOfferTile({super.key, required this.entry, this.businessName = ''});

  String _discountLabel(OfferItem o, String symbol) {
    if (o.discountType == 'percentage') return '${o.discountValue.toInt()}%';
    return '${o.discountValue.toInt()} $symbol';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cart = CartProvider.of(context);
    final offer = entry.offer;
    final symbol = 'EGP';

    void openDetail() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OfferDetailsScreen(
            offer: offer,
            businessId: entry.businessId,
            viewOnly: true,
          ),
        ),
      );
    }

    final thumb = offer.imageUrl != null
        ? Image.network(
            ApiConfig.assetUrl(offer.imageUrl!),
            width: 64,
            height: 64,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(
              Icons.card_giftcard_outlined,
              size: 26,
              color: AppColors.grey,
            ),
          )
        : const Icon(
            Icons.card_giftcard_outlined,
            size: 26,
            color: AppColors.grey,
          );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------- المتجر فوق يمين ----------
          if (businessName.isNotEmpty)
            Row(
              children: [
                const Icon(
                  Icons.storefront_outlined,
                  size: 14,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    businessName,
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
            ),
          const SizedBox(height: 10),

          // ---------- المحتوى يمين + الصورة شمال ----------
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
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              t.tr('cart_offer'),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _discountLabel(offer, symbol),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.red,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        offer.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          height: 1.45,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${t.tr('cart_offer_includes')}: ${entry.products.map((p) => p.name).join('، ')}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${entry.total.toStringAsFixed(2)} ج.م',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.accent,
                        ),
                      ),
                      // Below the offer's minimum purchase the bundle is at regular prices: say what is missing.
                      if (entry.usedUp) ...[
                        const SizedBox(height: 4),
                        Text(
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? (offer.usedByMeUp ? 'استخدمت العرض ده قبل كده، فهيتحسب بالسعر العادي' : 'العرض ده خلص، فهيتحسب بالسعر العادي')
                              : (offer.usedByMeUp ? 'You already used this offer, so it is at the regular price' : 'This offer is used up, so it is at the regular price'),
                          key: const Key('cart-offer-used-hint'),
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.red),
                        ),
                      ] else if (!entry.minimumMet) ...[
                        const SizedBox(height: 4),
                        Text(
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? 'الخصم بيتطبق لما منتجات العرض توصل ${(offer.minPurchase ?? 0).toStringAsFixed(0)} ج.م — ناقص ${entry.missingForMinimum.ceil()} ج.م'
                              : 'The discount applies once the offer\'s products reach ${(offer.minPurchase ?? 0).toStringAsFixed(0)} EGP — ${entry.missingForMinimum.ceil()} EGP to go',
                          key: const Key('cart-offer-min-hint'),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.red,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: openDetail,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 64,
                    height: 64,
                    color: AppColors.grey100,
                    child: thumb,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ---------- العدّد في النص + السلة شمال ----------
          Row(
            children: [
              Expanded(
                child: Center(
                  child: CartStepper(
                    quantity: entry.quantity,
                    onChanged: (q) => cart.updateOfferQuantity(offer.id, q),
                  ),
                ),
              ),
              _TrashButton(onRemove: () => cart.removeOffer(offer.id)),
            ],
          ),
        ],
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
      // and swallowed the tap, so the offer was never removed.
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
