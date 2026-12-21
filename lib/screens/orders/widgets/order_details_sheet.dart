import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../utils/number_format.dart';
import '../../../../config/api_config.dart';
import '../../../services/order_service.dart';
import '../../../services/branch_service.dart';
import '../../../services/wallet_service.dart';
import 'order_status_meta.dart';

class OrderDetailsSheet extends StatefulWidget {
  final CustomerOrderItem order;

  const OrderDetailsSheet({super.key, required this.order});

  @override
  State<OrderDetailsSheet> createState() => _OrderDetailsSheetState();
}

class _OrderDetailsSheetState extends State<OrderDetailsSheet> {
  Map<String, dynamic>? _branch;
  bool _loadingBranch = false;
  List<Map<String, dynamic>> _earnedRewards = [];
  String get _cur => AppLocalizations.of(context).tr('wallet_egp');

  @override
  void initState() {
    super.initState();
    _loadBranch();
    _loadEarnedRewards();
  }

  // Rewards granted from this order once it was delivered (e.g. bulk purchase)
  Future<void> _loadEarnedRewards() async {
    if (widget.order.status != 'delivered') return;
    try {
      final all = await WalletService.myEnjoyedRewards();
      if (mounted) {
        setState(() {
          _earnedRewards = all
              .where((r) => r['order_id']?.toString() == widget.order.id)
              .toList();
        });
      }
    } catch (_) {
      // best-effort
    }
  }

  Future<void> _loadBranch() async {
    final order = widget.order;
    if (order.shippingMethod != 'branch' || order.branchId == null) return;
    final businessId = order.businessId;
    if (businessId == null) return;
    setState(() => _loadingBranch = true);
    try {
      final list = await BranchService.fetchForBusiness(businessId);
      if (mounted) {
        _branch = list.firstWhere(
          (b) => b['id'].toString() == order.branchId,
          orElse: () => <String, dynamic>{},
        );
      }
    } catch (_) {
      // best-effort
    } finally {
      if (mounted) setState(() => _loadingBranch = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final order = widget.order;
    final color = statusColor(order.status);
    final isBranch = order.shippingMethod == 'branch';
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final dateStr =
        '${order.createdAt.day}/${order.createdAt.month}/${order.createdAt.year}  ${order.createdAt.hour}:${order.createdAt.minute.toString().padLeft(2, '0')}';

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsetsDirectional.only(
                start: 20,
                top: 16,
                bottom: 24,
                end: 5,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '#${order.orderNumber}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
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
                          t.tr('order_status_${order.status}'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${t.tr('order_date')}: $dateStr',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Order QR code (show to the store to scan)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Column(
                        children: [
                          QrImageView(
                            data: order.orderNumber,
                            version: QrVersions.auto,
                            size: 180,
                            backgroundColor: AppColors.white,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            order.orderNumber,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            t.tr('order_show_qr_hint'),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textHint,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Store
                  if (order.businessName != null)
                    Row(
                      children: [
                        if (order.businessLogo != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              ApiConfig.assetUrl(order.businessLogo!),
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.store,
                                size: 40,
                                color: AppColors.textHint,
                              ),
                            ),
                          )
                        else
                          const Icon(
                            Icons.store,
                            size: 40,
                            color: AppColors.textHint,
                          ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.tr('order_store'),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textHint,
                                ),
                              ),
                              Text(
                                order.businessName!,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                  const SizedBox(height: 18),
                  Text(
                    t.tr('order_items'),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (order.items.isEmpty)
                    Text('-', style: const TextStyle(color: AppColors.textHint))
                  else
                    ..._buildOrderLines(context, order),

                  const SizedBox(height: 14),
                  _row(
                    t.tr('order_subtotal'),
                    '${order.subtotal.toStringAsFixed(2)} $_cur',
                  ),
                  if (order.offerTitle != null && order.offerTitle!.isNotEmpty)
                    _row(
                      t.tr('order_offer'),
                      order.offerTitle!,
                      valueColor: AppColors.success,
                    ),
                  if (order.rewardTitle != null &&
                      order.rewardTitle!.isNotEmpty &&
                      !(order.rewardDiscount > 0 && order.shippingFee == 0))
                    _row(
                      t.tr('order_reward'),
                      order.rewardTitle!,
                      valueColor: AppColors.success,
                    ),
                  if (order.discount > 0)
                    _row(
                      t.tr('order_discount'),
                      '-${order.discount.toStringAsFixed(2)} $_cur',
                      valueColor: AppColors.success,
                    ),
                  if (order.voucherCode != null &&
                      order.voucherCode!.isNotEmpty)
                    _row(
                      t.tr('order_voucher'),
                      order.voucherCode!,
                      valueColor: AppColors.success,
                    ),
                  if (order.eventTitle != null && order.eventTitle!.isNotEmpty)
                    _row(
                      t.tr('order_event'),
                      order.eventTitle!,
                      valueColor: AppColors.success,
                    ),
                  if (order.cashbackUsed > 0)
                    _row(
                      t.tr('order_cashback_used'),
                      '-${order.cashbackUsed.toStringAsFixed(2)} $_cur',
                      valueColor: AppColors.success,
                    ),
                  if (order.networkCreditsUsed > 0)
                    _row(
                      t.tr('network_order_used').replaceAll('{n}', '${order.networkCreditsUsed}'),
                      '-${order.networkDiscount.toStringAsFixed(2)} $_cur',
                      valueColor: AppColors.success,
                    ),
                  if (!isBranch) _shippingRow(context, order),
                  const Divider(height: 18),
                  _row(
                    t.tr('order_total'),
                    '${formatCompactNumber(order.total.toStringAsFixed(2), isArabic: isArabic)} $_cur',
                    bold: true,
                  ),
                  if (order.pointsEarned > 0) ...[
                    const SizedBox(height: 6),
                    _row(
                      t.tr('order_points_earned'),
                      '+${order.pointsEarned} ${t.tr('points_unit')}',
                      valueColor: AppColors.accent,
                    ),
                  ],
                  if (order.networkCreditsShown > 0) ...[
                    const SizedBox(height: 6),
                    _row(
                      t.tr('network_earn_label'),
                      t.tr(order.networkEarnPaid ? 'network_order_earned' : 'network_order_will_earn')
                          .replaceAll('{n}', '${order.networkCreditsShown}'),
                      valueColor: AppColors.accent,
                    ),
                  ],
                  if (order.cashbackEarned > 0) ...[
                    const SizedBox(height: 6),
                    _row(
                      t.tr('order_cashback_earned'),
                      '+${order.cashbackEarned.toStringAsFixed(2)} $_cur',
                      valueColor: AppColors.success,
                    ),
                  ],

                  if (_earnedRewards.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      t.tr('order_rewards_earned'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._earnedRewards.map((r) => _earnedRewardCard(r, t)),
                  ],

                  if (isBranch || order.paymentMethod != null) ...[
                    const SizedBox(height: 14),
                    _row(
                      t.tr('order_payment'),
                      isBranch
                          ? t.tr('checkout_fulfillment_pickup')
                          : order.paymentMethod!,
                    ),
                  ],

                  if (isBranch) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.tr('order_pickup_branch'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (_loadingBranch)
                            const SkeletonSection(lines: 1)
                          else if (_branch != null && _branch!.isNotEmpty) ...[
                            Row(
                              children: [
                                const Icon(
                                  Icons.store_outlined,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _branch!['name']?.toString() ?? '',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if ((_branch!['address']?.toString() ?? '')
                                .isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 15,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _branch!['address']?.toString() ?? '',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if ((_branch!['phone']?.toString() ?? '')
                                .isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.phone_outlined,
                                    size: 15,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${t.tr('checkout_branch_phone')}: ${_branch!['phone']}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if ((_branch!['city']?.toString() ?? '')
                                .isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_city_outlined,
                                    size: 15,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${t.tr('checkout_governorate')}: ${_branch!['city']}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ] else
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(
                                t.tr('checkout_no_branches'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],

                  if (order.shippingAddress != null ||
                      order.shippingGovernorate != null ||
                      order.shippingCity != null ||
                      order.shippingDistrict != null ||
                      order.shippingPhone != null) ...[
                    const SizedBox(height: 18),
                    Text(
                      t.tr('order_shipping_address'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (order.shippingAddress != null)
                            Text(
                              order.shippingAddress!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            [
                                  if (order.shippingGovernorate != null)
                                    order.shippingGovernorate,
                                  if (order.shippingCity != null)
                                    order.shippingCity,
                                  if (order.shippingDistrict != null)
                                    order.shippingDistrict,
                                ]
                                .where((e) => e != null && e.isNotEmpty)
                                .join(' - '),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (order.shippingPhone != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              order.shippingPhone!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  if (order.notes != null && order.notes!.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      t.tr('order_notes'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Text(
                        order.notes!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildOrderLines(BuildContext context, CustomerOrderItem order) {
    final Map<String, List<OrderItem>> bundles = {};
    final List<OrderItem> standalone = [];
    for (final it in order.items) {
      if (it.offerId != null && it.offerId!.isNotEmpty) {
        bundles.putIfAbsent(it.offerId!, () => []).add(it);
      } else {
        standalone.add(it);
      }
    }
    final widgets = <Widget>[];
    final t2 = AppLocalizations.of(context);
    for (final it in standalone) {
      widgets.add(_productLine(it, t: t2));
    }
    bundles.forEach((offerId, items) {
      widgets.add(_offerBundle(context, order, items, t: t2));
    });
    return widgets;
  }

  Widget _productLine(
    OrderItem it, {
    bool inset = false,
    required AppLocalizations t,
  }) {
    final line = it.price * it.quantity;
    final hasDiscount = it.originalPrice > it.price;
    return Container(
      margin: EdgeInsets.only(bottom: inset ? 8 : 10, top: inset ? 8 : 0),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          if (it.imageUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                ApiConfig.assetUrl(it.imageUrl!),
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.image,
                  size: 44,
                  color: AppColors.textHint,
                ),
              ),
            )
          else
            const Icon(Icons.image, size: 44, color: AppColors.textHint),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        it.name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (it.isFreebie)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFF4CAF50,
                          ).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          t.tr('reward_type_freebie'),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.successDark,
                          ),
                        ),
                      ),
                  ],
                ),
                if (it.isFreebie)
                  Text(
                    '${it.quantity} x 0 $_cur',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  )
                else if (hasDiscount)
                  Text(
                    '${it.quantity} x ${it.originalPrice.toStringAsFixed(2)} $_cur',
                    style: const TextStyle(
                      fontSize: 11,
                      decoration: TextDecoration.lineThrough,
                      color: AppColors.grey,
                    ),
                  )
                else
                  Text(
                    '${it.quantity} x ${it.price.toStringAsFixed(2)} $_cur',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            it.isFreebie
                ? t.tr('reward_free')
                : '${line.toStringAsFixed(2)} $_cur',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: it.isFreebie
                  ? AppColors.successGreen
                  : (hasDiscount ? AppColors.red : AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _offerBundle(
    BuildContext context,
    CustomerOrderItem order,
    List<OrderItem> items, {
    required AppLocalizations t,
  }) {
    final isRtl = Localizations.localeOf(context).languageCode == 'ar';
    final title =
        items.first.offerTitle ?? order.offerTitle ?? (isRtl ? 'عرض' : 'Offer');
    final total = items.fold(0.0, (s, it) => s + it.price * it.quantity);
    final original = items.fold(
      0.0,
      (s, it) => s + it.originalPrice * it.quantity,
    );
    final saved = original - total;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isRtl ? 'عرض' : 'Offer',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (saved > 0)
                  Text(
                    '-${saved.toStringAsFixed(2)} $_cur',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.red,
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),
          ...items.map((it) => _productLine(it, inset: true, t: t)),
        ],
      ),
    );
  }

  Widget _shippingRow(BuildContext context, CustomerOrderItem order) {
    final t = AppLocalizations.of(context);
    final isFreeShipReward =
        order.rewardDiscount > 0 &&
        order.shippingFee == 0 &&
        (order.rewardTitle?.isNotEmpty ?? false);
    if (isFreeShipReward) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row(
            t.tr('order_shipping'),
            '${order.rewardDiscount.toStringAsFixed(2)} $_cur',
            lineThrough: true,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Row(
              children: [
                Icon(Icons.check_circle, size: 14, color: AppColors.success),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    t
                        .tr('reward_free_shipping_applied')
                        .replaceAll('{0}', order.rewardTitle ?? ''),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.success,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _row(
            '',
            t.tr('checkout_free_delivery'),
            valueColor: AppColors.success,
          ),
        ],
      );
    }
    return _row(
      t.tr('order_shipping'),
      order.shippingFee > 0
          ? '${order.shippingFee.toStringAsFixed(2)} $_cur'
          : t.tr('checkout_free_delivery'),
    );
  }

  // Card for a reward earned from this delivered order (e.g. bulk purchase)
  Widget _earnedRewardCard(Map<String, dynamic> r, AppLocalizations t) {
    final name = r['name']?.toString() ?? '';
    final status = r['status']?.toString();
    final statusLabel = status == 'granted'
        ? t.tr('gift_available')
        : status == 'active'
        ? t.tr('wallet_active')
        : status == 'used'
        ? t.tr('wallet_used')
        : '';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.successGreen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.successGreen.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.card_giftcard_rounded,
            size: 20,
            color: AppColors.successDark,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.successDark,
              ),
            ),
          ),
          if (statusLabel.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.successGreen.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                statusLabel,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.successDark,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
    bool lineThrough = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: bold ? AppColors.textPrimary : AppColors.textSecondary,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            value,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontSize: bold ? 15 : 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              color:
                  valueColor ??
                  (bold ? AppColors.textPrimary : AppColors.textPrimary),
              decoration: lineThrough ? TextDecoration.lineThrough : null,
            ),
          ),
        ],
      ),
    );
  }
}
