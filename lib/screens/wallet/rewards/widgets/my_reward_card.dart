import 'package:flutter/material.dart';
import '../../../../config/api_config.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import 'reward_display_utils.dart';
import 'reward_status_chip.dart';

class MyRewardCard extends StatelessWidget {
  final Map<String, dynamic> reward;
  final VoidCallback onTap;
  final VoidCallback onEnjoy;

  const MyRewardCard({
    super.key,
    required this.reward,
    required this.onTap,
    required this.onEnjoy,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final status = reward['status']?.toString();
    final rewardData = reward['reward'] as Map<String, dynamic>?;
    final data = rewardData ?? reward;

    final businessName =
        reward['business_name']?.toString() ??
        data['business_name']?.toString() ??
        '';
    final rewardName = rewardDisplayName(data);
    final rewardValueText = rewardDisplayValue(data, t);
    final trigger = rewardTriggerLabel(data, t);
    final rewardType = data['reward_type']?.toString();
    final discountType = data['discount_type']?.toString();
    final isFreebie = discountType == 'free_product' || rewardType == 'freebie';
    final productImage = data['product_image']?.toString();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rewardName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (businessName.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            businessName,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.grey600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  RewardStatusChip(status: status),
                ],
              ),
              if (rewardValueText.isNotEmpty || trigger.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (rewardValueText.isNotEmpty) ...[
                      Icon(
                        Icons.local_offer,
                        size: 16,
                        color: isFreebie
                            ? AppColors.accentLight
                            : AppColors.info,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          rewardValueText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isFreebie
                                ? AppColors.accent
                                : AppColors.infoDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                    if (trigger.isNotEmpty) ...[
                      const Icon(
                        Icons.touch_app,
                        size: 16,
                        color: AppColors.accentLight,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          trigger,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
              if (isFreebie) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (productImage != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          ApiConfig.assetUrl(productImage),
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.redeem,
                            size: 30,
                            color: AppColors.accentLight,
                          ),
                        ),
                      ),
                    if (productImage != null) const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rewardValueText,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accentLight,
                            ),
                          ),
                          Text(
                            rewardName,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_left, color: AppColors.grey300),
                  ],
                ),
              ],
              if (status == 'granted') ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onEnjoy,
                    icon: const Icon(Icons.star, size: 18),
                    label: Text(
                      t.tr('rewards_enjoy_button'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentLight,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
