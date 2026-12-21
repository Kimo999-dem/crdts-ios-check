import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import 'reward_display_utils.dart';

class UpcomingRewardCard extends StatelessWidget {
  final Map<String, dynamic> reward;

  const UpcomingRewardCard({super.key, required this.reward});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final rewardName = rewardDisplayName(reward);
    final rewardValueText = rewardDisplayValue(reward, t);
    final trigger = rewardTriggerLabel(reward, t);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: AppColors.grey50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                          color: AppColors.grey600,
                        ),
                      ),
                      if (rewardValueText.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          rewardValueText,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.grey500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Icon(
                  Icons.lock_outline,
                  color: AppColors.grey400,
                  size: 20,
                ),
              ],
            ),
            if (trigger.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 14,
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
              ),
            ],
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.grey200,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  t.tr('rewards_upcoming_locked'),
                  style: const TextStyle(
                    color: AppColors.grey600,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
