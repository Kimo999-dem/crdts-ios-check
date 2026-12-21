import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../themes/themes.dart';
import '../../providers/cart_provider.dart';
import '../../services/offer_service.dart';

class CouponSheet extends StatelessWidget {
  const CouponSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.black54,
      builder: (_) => const CouponSheet(),
    );
  }

  String _discountLabel(OfferItem o) {
    if (o.discountType == 'fixed')
      return '${o.discountValue.toStringAsFixed(0)} EGP';
    return '${o.discountValue.toStringAsFixed(0)}%';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final maxHeight = MediaQuery.of(context).size.height * 0.85;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 5,
            decoration: BoxDecoration(
              color: AppColors.grey300,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    t.tr('coupon_title'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),
          Expanded(
            child: ListenableBuilder(
              listenable: CartProvider.of(context),
              builder: (ctx, _) {
                final cart = CartProvider.of(ctx);
                if (cart.offers.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        t.tr('coupon_empty'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textHint),
                      ),
                    ),
                  );
                }
                final selectedId = cart.selectedOffer?.id;
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  itemCount: cart.offers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final o = cart.offers[i];
                    final applicable = cart.isOfferApplicable(o);
                    final isSelected = o.id == selectedId;
                    return _OfferCard(
                      offer: o,
                      discountLabel: _discountLabel(o),
                      applicable: applicable,
                      isSelected: isSelected,
                      onTap: applicable
                          ? () {
                              cart.selectOffer(isSelected ? null : o.id);
                              Navigator.of(ctx).pop();
                            }
                          : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  final OfferItem offer;
  final String discountLabel;
  final bool applicable;
  final bool isSelected;
  final VoidCallback? onTap;

  const _OfferCard({
    required this.offer,
    required this.discountLabel,
    required this.applicable,
    required this.isSelected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: applicable ? AppColors.white : AppColors.sectionGray,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? AppColors.success : AppColors.divider,
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: applicable
            ? [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: applicable
                        ? AppColors.accent.withValues(alpha: 0.12)
                        : AppColors.grey300,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.local_offer_outlined,
                    size: 22,
                    color: applicable ? AppColors.accent : AppColors.textHint,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: applicable
                              ? AppColors.textPrimary
                              : AppColors.textHint,
                        ),
                      ),
                      if (offer.description != null &&
                          offer.description!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            offer.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        discountLabel,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: applicable
                              ? AppColors.accent
                              : AppColors.textHint,
                        ),
                      ),
                      if (!applicable && offer.minPurchase != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${t.tr('coupon_buy_more')} (${(offer.minPurchase! - CartProvider.of(context).totalPrice).toStringAsFixed(0)} EGP)',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textHint,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (isSelected)
                  const Icon(
                    Icons.check_circle,
                    color: AppColors.success,
                    size: 22,
                  )
                else if (applicable)
                  Icon(
                    Icons.radio_button_off,
                    color: AppColors.textHint,
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
