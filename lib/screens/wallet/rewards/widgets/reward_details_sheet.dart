import 'package:flutter/material.dart';
import '../../../../config/api_config.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import 'freebie_product_picker_sheet.dart';
import 'reward_detail_row.dart';
import 'reward_display_utils.dart';
import 'reward_freebie_info_box.dart';
import 'reward_status_chip.dart';

void showRewardDetailsSheet(
  BuildContext context, {
  required Map<String, dynamic> reward,
  required VoidCallback onEnjoy,
  required void Function(String code, String rewardName, String valueText)
  onShowClaimCode,
  VoidCallback? onAddToCart,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => RewardDetailsSheet(
      reward: reward,
      onEnjoy: onEnjoy,
      onShowClaimCode: onShowClaimCode,
      onAddToCart: onAddToCart,
    ),
  );
}

class RewardDetailsSheet extends StatelessWidget {
  final Map<String, dynamic> reward;
  final VoidCallback onEnjoy;
  final void Function(String code, String rewardName, String valueText)
  onShowClaimCode;
  final VoidCallback? onAddToCart;

  const RewardDetailsSheet({
    super.key,
    required this.reward,
    required this.onEnjoy,
    required this.onShowClaimCode,
    this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final status = reward['status']?.toString();
    final rewardData = reward['reward'] as Map<String, dynamic>?;
    final data = rewardData ?? reward;

    final rewardName = rewardDisplayName(data);
    final rewardValueText = rewardDisplayValue(data, t);
    final trigger = rewardTriggerLabel(data, t);
    final businessName = reward['business_name']?.toString() ?? '';
    final createdAt = reward['created_at'];
    final orderId = reward['order_id'];
    final orderNumber = reward['order_number'];
    final description =
        reward['description']?.toString() ??
        data['description']?.toString() ??
        '';
    final rewardType = data['reward_type']?.toString();
    final discountType = data['discount_type']?.toString();
    final isFreebie = discountType == 'free_product' || rewardType == 'freebie';
    final productImage = data['product_image']?.toString();
    final productName = data['product_name']?.toString();
    final claimCode =
        reward['claim_code']?.toString() ?? data['claim_code']?.toString();
    // A freebie can offer SEVERAL products — the customer picks the one
    // that becomes the free item.
    final freebieProducts = isFreebie
        ? freebieChoicesFromReward(reward)
        : const <FreebieChoice>[];
    // Add-to-cart is offered exactly once: only while the reward is still
    // granted (untouched). After enjoy/order/delivery the row is active/used
    // and the buttons below disappear, so a free product can never be
    // grabbed twice from this sheet.
    final canAddToCart =
        onAddToCart != null &&
        isFreebie &&
        freebieProducts.isNotEmpty &&
        status == 'granted';
    final canRedeemAtBranch =
        claimCode != null &&
        claimCode.isNotEmpty &&
        status != 'used' &&
        status != 'expired' &&
        reward['is_used'] != true;

    final bottomInset = MediaQuery.of(context).padding.bottom;
    final screenHeight = MediaQuery.of(context).size.height;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.75),
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 12, 24, 16 + bottomInset),
        // Scrollable: long freebie sheets used to overflow by ~74px and paint
        // the yellow/black stripe. The header/footer stay, the body scrolls.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.grey300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (isFreebie && productImage != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        ApiConfig.assetUrl(productImage),
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.redeem,
                          size: 44,
                          color: AppColors.accentLight,
                        ),
                      ),
                    ),
                  if (isFreebie && productImage != null)
                    const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      rewardName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.grey700,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              RewardDetailRow(
                label: t.tr('reward_detail_store'),
                value: businessName,
                icon: Icons.store,
              ),
              if (rewardValueText.isNotEmpty)
                RewardDetailRow(
                  label: t.tr('reward_detail_value'),
                  value: rewardValueText,
                  icon: Icons.local_offer,
                ),
              if (isFreebie && productName != null) ...[
                const SizedBox(height: 4),
                RewardFreebieInfoBox(
                  productName: productName,
                  rewardName: rewardName,
                  productImage: productImage,
                ),
              ],
              if (freebieProducts.length > 1) ...[
                const SizedBox(height: 10),
                Text(
                  t.tr('reward_free_picker_subtitle'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.grey600,
                  ),
                ),
                const SizedBox(height: 6),
                ...freebieProducts.map(
                  (choice) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.card_giftcard,
                          size: 15,
                          color: AppColors.accentLight,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            choice.name,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (trigger.isNotEmpty)
                RewardDetailRow(
                  label: t.tr('reward_detail_reason'),
                  value: trigger,
                  icon: Icons.touch_app,
                ),
              if (createdAt != null) ...[
                const SizedBox(height: 8),
                RewardDetailRow(
                  label: t.tr('reward_detail_granted_at'),
                  value: formatRewardDate(createdAt),
                  icon: Icons.schedule,
                ),
              ],
              if (orderId != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.receipt_long,
                      size: 20,
                      color: AppColors.grey600,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${t.tr('reward_detail_from_order')}${orderNumber ?? orderId}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.grey800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 18,
                      color: AppColors.infoMedium,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.tr('reward_detail_applied_on_delivery'),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.infoDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (canRedeemAtBranch) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onShowClaimCode(claimCode, rewardName, rewardValueText);
                    },
                    icon: const Icon(Icons.qr_code, size: 18),
                    label: Text(
                      t.tr('reward_claim_show_code'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.accentLight,
                      side: const BorderSide(color: AppColors.accentLight),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
              if (canAddToCart) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onAddToCart!();
                    },
                    icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                    label: Text(
                      t.tr('reward_add_to_cart'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.accentLight,
                      side: const BorderSide(color: AppColors.accentLight),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
              if (status == 'granted') ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onEnjoy();
                    },
                    icon: const Icon(Icons.star, size: 18),
                    label: Text(
                      t.tr('rewards_enjoy_button'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentLight,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
              if (status != 'granted') ...[
                const SizedBox(height: 12),
                Center(child: RewardStatusChip(status: status, fontSize: 13)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
