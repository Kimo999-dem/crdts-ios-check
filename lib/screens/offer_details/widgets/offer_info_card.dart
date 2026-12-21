import 'package:flutter/material.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/offer_service.dart';
import '../../../../l10n/app_localizations.dart';

class OfferInfoCard extends StatelessWidget {
  final OfferItem offer;

  const OfferInfoCard({super.key, required this.offer});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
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
          Row(
            children: [
              const Icon(
                Icons.discount_outlined,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                _discountText(offer),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          if (offer.minPurchase != null && offer.minPurchase! > 0) ...[
            const SizedBox(height: 12),
            _row(
              t.tr('offer_min_purchase'),
              '${offer.minPurchase!.toStringAsFixed(0)} EGP',
            ),
          ],
          if (offer.endDate != null) ...[
            const SizedBox(height: 8),
            _row(t.tr('offer_valid_until'), _date(offer.endDate!)),
          ],
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  String _date(DateTime d) => '${d.year}-${_pad(d.month)}-${_pad(d.day)}';

  String _pad(int n) => n.toString().padLeft(2, '0');

  String _discountText(OfferItem offer) {
    if (offer.discountType == 'percentage') {
      return '${offer.discountValue.toStringAsFixed(0)}% OFF';
    } else if (offer.discountType == 'fixed') {
      return '${offer.discountValue.toStringAsFixed(0)} EGP OFF';
    } else if (offer.discountType == 'buy_x_get_y') {
      return 'Buy X Get Y';
    }
    return '';
  }
}
