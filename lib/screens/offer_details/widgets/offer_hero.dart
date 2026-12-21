import 'package:flutter/material.dart';
import '../../../../config/api_config.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/offer_service.dart';
import '../../../../l10n/app_localizations.dart';

class OfferHero extends StatelessWidget {
  final OfferItem offer;

  const OfferHero({super.key, required this.offer});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Stack(
      children: [
        SizedBox(
          width: double.infinity,
          height: 220,
          child: offer.imageUrl != null && offer.imageUrl!.isNotEmpty
              ? Image.network(
                  ApiConfig.assetUrl(offer.imageUrl!),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _placeholder(),
                )
              : _placeholder(),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                AppColors.black.withValues(alpha: 0.65),
              ],
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _typeLabel(t, offer.discountType),
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                offer.title,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (offer.description != null &&
                  offer.description!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  offer.description!,
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _placeholder() => Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: [AppColors.primary, AppColors.accent]),
    ),
    child: const Center(
      child: Icon(
        Icons.local_offer_outlined,
        size: 56,
        color: AppColors.white54,
      ),
    ),
  );

  String _typeLabel(AppLocalizations t, String type) {
    if (type == 'percentage') return t.tr('offer_type_percentage');
    if (type == 'fixed') return t.tr('offer_type_fixed');
    if (type == 'buy_x_get_y') return t.tr('offer_type_buy_x_get_y');
    return type;
  }
}
