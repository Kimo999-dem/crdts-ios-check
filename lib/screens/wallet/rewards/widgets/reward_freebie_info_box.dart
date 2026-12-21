import 'package:flutter/material.dart';
import '../../../../config/api_config.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';

class RewardFreebieInfoBox extends StatelessWidget {
  final String productName;
  final String rewardName;
  final String? productImage;

  const RewardFreebieInfoBox({
    super.key,
    required this.productName,
    required this.rewardName,
    this.productImage,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.accentLight.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.accentLight.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          if (productImage != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                ApiConfig.assetUrl(productImage!),
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.redeem,
                  size: 40,
                  color: AppColors.accentLight,
                ),
              ),
            ),
          if (productImage != null) const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  productName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (rewardName.isNotEmpty)
                  Text(
                    rewardName,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.grey600,
                    ),
                  ),
                Text(
                  t.tr('reward_free_included'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
