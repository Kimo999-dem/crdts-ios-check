import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/gift_card_store_service.dart';
import 'gift_card_order_details_sheet.dart';

class GiftCardOrderCard extends StatelessWidget {
  final GiftCardOrderItem order;

  const GiftCardOrderCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final color = statusColor(order.status);
    final statusLabel = switch (order.status) {
      'pending' => t.tr('order_status_pending'),
      'approved' => t.tr('order_status_approved'),
      'issued' => t.tr('order_status_delivered'),
      'cancelled' => t.tr('order_status_rejected'),
      _ => order.status.toUpperCase(),
    };
    final payLabel = order.paymentMethod == 'branch'
        ? t.tr('gift_card_pay_branch')
        : t.tr('gift_card_pay_cash');

    return GestureDetector(
      onTap: () => showGiftCardOrderDetails(context, order),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child:
                    order.templateImage != null &&
                        order.templateImage!.isNotEmpty
                    ? Image.network(
                        order.templateImage!,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _placeholder(),
                      )
                    : _placeholder(),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.templateName.isNotEmpty
                                ? order.templateName
                                : t.tr('wallet_gift_cards'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // The headline is what the customer PAID.
                        Text(
                          '${order.totalPrice.toStringAsFixed(0)} EGP',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        // The card value sits right next to it: they differ
                        // whenever the store sells a card below its face value.
                        Text(
                          '${t.tr('gift_card_details_value')}: ${order.totalValue.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.textHint.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$payLabel · ${t.tr('gift_card_order_quantity')}: ${order.quantity}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${t.tr('gift_card_order_by')} ${order.buyerName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textHint,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${order.createdAt.day}/${order.createdAt.month}/${order.createdAt.year}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: 56,
      height: 56,
      color: AppColors.backgroundLight,
      child: const Icon(
        Icons.card_giftcard,
        color: AppColors.textHint,
        size: 28,
      ),
    );
  }
}

Color statusColor(String status) {
  switch (status) {
    case 'pending':
      return AppColors.accent;
    case 'approved':
      return AppColors.info;
    case 'issued':
      return AppColors.success;
    case 'cancelled':
      return AppColors.error;
    default:
      return AppColors.textHint;
  }
}
