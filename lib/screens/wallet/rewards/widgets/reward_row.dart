import 'package:flutter/material.dart';
import '../../../../config/api_config.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/wallet_service.dart';
import '../../widgets/store_logo.dart';

class RewardRow extends StatelessWidget {
  final Map<String, dynamic> item;
  const RewardRow({super.key, required this.item});

  static String _formatDate(BuildContext context, String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  static String _valueLabel(AppLocalizations t, Map<String, dynamic> item) {
    final type = (item['reward_type'] as String? ?? '').toLowerCase();
    final value = WalletService.toDouble(item['reward_value']);
    if (type == 'cashback' && value > 0) {
      return '+${value.toStringAsFixed(2)} ${t.tr('wallet_egp')}';
    }
    if (type == 'discount' && value > 0) {
      return '${value.toStringAsFixed(0)} ${t.tr('wallet_egp')} ${t.tr('reward_discount_label')}';
    }
    if (type == 'points' && value > 0) {
      return '+${value.toStringAsFixed(0)} ${t.tr('wallet_points_unit')}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final pointsSpent = WalletService.toInt(item['points_spent']);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showDetails(context, t),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              StoreLogo(logoUrl: item['business_logo'] as String?),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (item['reward_name'] as String?) ?? '',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      (item['business_name'] as String?) ?? '',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textHint,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          _formatDate(context, item['created_at'] as String?),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textHint,
                          ),
                        ),
                        if (_valueLabel(t, item).isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successGreen.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _valueLabel(t, item),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.successDark,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (pointsSpent > 0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '-$pointsSpent ${t.tr('wallet_points_unit')}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.error,
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.textHint,
                      size: 16,
                    ),
                  ],
                )
              else
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textHint,
                  size: 16,
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetails(BuildContext context, AppLocalizations t) {
    final date = _formatDate(context, item['created_at'] as String?);
    final value = _valueLabel(t, item);
    final orderNumber = item['order_number'] as String?;
    final rewardType = (item['reward_type'] as String? ?? '').toLowerCase();
    final isFreebie = rewardType == 'freebie';
    final productImage = item['product_image'] as String?;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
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
                        color: AppColors.textHint,
                      ),
                    ),
                  )
                else
                  StoreLogo(
                    logoUrl: item['business_logo'] as String?,
                    size: 44,
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (item['reward_name'] as String?) ?? '',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (isFreebie) ...[
                        const SizedBox(height: 2),
                        Text(
                          (item['business_name'] as String?) ?? '',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _detailRow(
              t.tr('reward_detail_store'),
              (item['business_name'] as String?) ?? '-',
            ),
            _detailRow(
              t.tr('reward_detail_date'),
              date.isNotEmpty ? date : '-',
            ),
            _detailRow(
              t.tr('reward_detail_type'),
              _typeLabel(t, item['reward_type'] as String?),
            ),
            if (value.isNotEmpty)
              _detailRow(t.tr('reward_detail_value'), value),
            if (orderNumber != null && orderNumber.isNotEmpty)
              _detailRow(
                t.tr('reward_detail_reason'),
                '${t.tr('order_number_label')} $orderNumber',
              ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                t.tr('reward_detail_applied_on_delivery'),
                style: const TextStyle(fontSize: 12, color: AppColors.textHint),
              ),
            ),
            if (isFreebie) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.successGreen.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.successGreen.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: AppColors.successGreen,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.tr('reward_free_included'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.successDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _typeLabel(AppLocalizations t, String? type) {
    switch ((type ?? '').toLowerCase()) {
      case 'cashback':
        return t.tr('reward_type_cashback');
      case 'discount':
        return t.tr('reward_type_discount');
      case 'points':
        return t.tr('reward_type_points');
      case 'freebie':
        return t.tr('reward_type_freebie');
      default:
        return t.tr('reward_type_other');
    }
  }
}
