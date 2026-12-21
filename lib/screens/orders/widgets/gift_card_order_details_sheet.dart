import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/gift_card_store_service.dart';

void showGiftCardOrderDetails(BuildContext context, GiftCardOrderItem order) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _GiftCardOrderDetailsSheet(order: order),
  );
}

class _GiftCardOrderDetailsSheet extends StatelessWidget {
  final GiftCardOrderItem order;

  const _GiftCardOrderDetailsSheet({required this.order});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isRTL = t.locale.languageCode == 'ar';
    final color = statusColor(order.status);
    final statusLabel = switch (order.status) {
      'pending' => t.tr('order_status_pending'),
      'approved' => t.tr('order_status_approved'),
      'issued' => t.tr('order_status_delivered'),
      'cancelled' => t.tr('order_status_rejected'),
      _ => order.status.toUpperCase(),
    };
    final created = _formatDate(order.createdAt, isRTL);

    return Directionality(
      textDirection: isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, scroll) => Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child:
                              order.templateImage != null &&
                                  order.templateImage!.isNotEmpty
                              ? Image.network(
                                  order.templateImage!,
                                  width: 64,
                                  height: 64,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => _placeholder(64),
                                )
                              : _placeholder(64),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.templateName.isNotEmpty
                                    ? order.templateName
                                    : t.tr('wallet_gift_cards'),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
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
                                    fontWeight: FontWeight.w700,
                                    color: color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (order.businessName != null &&
                        order.businessName!.isNotEmpty)
                      _row(
                        t.tr('gift_card_details_business'),
                        order.businessName!,
                      ),
                    if (order.branchId != null &&
                        order.branchId!.isNotEmpty &&
                        order.paymentMethod == 'branch') ...[
                      _row(
                        t.tr('gift_card_details_branch'),
                        order.branchName ?? order.branchId!,
                      ),
                      if (order.branchAddress != null &&
                          order.branchAddress!.isNotEmpty)
                        _row(
                          t.tr('gift_card_details_branch_address'),
                          order.branchAddress!,
                        ),
                      if (order.branchCity != null &&
                          order.branchCity!.isNotEmpty)
                        _row(
                          t.tr('gift_card_details_branch_city'),
                          order.branchCity!,
                        ),
                      if (order.branchPhone != null &&
                          order.branchPhone!.isNotEmpty)
                        _row(
                          t.tr('gift_card_details_phone'),
                          order.branchPhone!,
                        ),
                    ],
                    _row(t.tr('gift_card_order_by'), order.buyerName),
                    if (order.buyerPhone != null &&
                        order.buyerPhone!.isNotEmpty)
                      _row(t.tr('gift_card_details_phone'), order.buyerPhone!),
                    // The card VALUE (what the customer ends up with) and the
                    // PRICE (what they actually paid) are two different
                    // numbers — a 300 card can be sold for 250.
                    _row(
                      t.tr('gift_card_details_value'),
                      order.quantity > 1
                          ? '${order.totalValue.toStringAsFixed(0)} EGP'
                                ' (${order.amount.toStringAsFixed(0)} × ${order.quantity})'
                          : '${order.totalValue.toStringAsFixed(0)} EGP',
                    ),
                    _row(
                      t.tr('gift_card_order_quantity'),
                      order.quantity.toString(),
                    ),
                    _row(
                      t.tr('gift_card_paid_price'),
                      '${order.totalPrice.toStringAsFixed(0)} EGP',
                      valueColor: AppColors.primary,
                    ),
                    if (order.bonusValue > 0)
                      _row(
                        t.tr('gift_card_bonus_label'),
                        '${order.bonusValue.toStringAsFixed(0)} EGP',
                        valueColor: AppColors.success,
                      ),
                    _row(
                      t.tr('gift_card_payment_method'),
                      order.paymentMethod == 'branch'
                          ? t.tr('gift_card_details_pay_branch')
                          : t.tr('gift_card_details_pay_cash'),
                    ),
                    _row(t.tr('gift_card_details_ordered'), created),
                    if (order.customerMessage != null &&
                        order.customerMessage!.isNotEmpty)
                      _row(
                        t.tr('gift_card_customer_message'),
                        order.customerMessage!,
                      ),
                    const SizedBox(height: 18),
                    const Divider(height: 1, color: AppColors.divider),
                    const SizedBox(height: 14),
                    Center(
                      child: Column(
                        children: [
                          Text(
                            t.tr('gift_card_details_show_code'),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: QrImageView(
                              data: order.id,
                              version: QrVersions.auto,
                              size: 180,
                              backgroundColor: AppColors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            order.id,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textHint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1, color: AppColors.divider),
                    const SizedBox(height: 14),
                    Text(
                      t.tr('gift_card_details_contents'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (order.templateDescription != null &&
                        order.templateDescription!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          order.templateDescription!,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    if (order.presetAmounts.isNotEmpty) ...[
                      Text(
                        t.tr('gift_card_denominations'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: order.presetAmounts.asMap().entries.map((e) {
                          final price = e.key < order.prices.length
                              ? order.prices[e.key]
                              : '';
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.backgroundLight,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Text(
                              price.isNotEmpty
                                  ? '${e.value} EGP · $price EGP'
                                  : '${e.value} EGP',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (order.linkedProductNames.isNotEmpty) ...[
                      Text(
                        t.tr('gift_card_included_products'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...order.linkedProductNames.map((p) => _linkedItem(p)),
                      const SizedBox(height: 14),
                    ],
                    if (order.linkedOfferTitles.isNotEmpty) ...[
                      Text(
                        t.tr('gift_card_included_offers'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...order.linkedOfferTitles.map((p) => _linkedItem(p)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _linkedItem(LinkedRef ref) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: ref.imageUrl != null && ref.imageUrl!.isNotEmpty
                ? Image.network(
                    ref.imageUrl!,
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _placeholder(40),
                  )
                : _placeholder(40),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              ref.name,
              style: TextStyle(fontSize: 13, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder(double s) {
    return Container(
      width: s,
      height: s,
      color: AppColors.backgroundLight,
      child: Icon(Icons.image, color: AppColors.textHint, size: 20),
    );
  }
}

String _formatDate(DateTime d, bool isRTL) {
  final enMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final arMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  final months = isRTL ? arMonths : enMonths;
  final hr24 = d.hour;
  final hr = hr24 > 12 ? hr24 - 12 : (hr24 == 0 ? 12 : hr24);
  final ap = d.hour >= 12 ? (isRTL ? 'م' : 'PM') : (isRTL ? 'ص' : 'AM');
  final min = d.minute.toString().padLeft(2, '0');
  return '${months[d.month - 1]} ${d.day}, ${d.year} · $hr:$min $ap';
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
