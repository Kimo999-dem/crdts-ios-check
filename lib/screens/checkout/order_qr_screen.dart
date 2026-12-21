import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/order_service.dart';
import 'feedback_screen.dart';

/// Shown after a "pickup from branch" order: the customer shows this QR to the
/// store, and the store scans it to fulfil the order.
class OrderQrScreen extends StatelessWidget {
  final CustomerOrderItem order;

  const OrderQrScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final cur = isAr ? 'ج.م' : 'EGP';
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        // صفحة مودال: زرار الإغلاق شمال (الموك) مش يمين.
        leadingWidth: 0,
        leading: const SizedBox.shrink(),
        actions: [
          IconButton(
            icon: const Icon(Icons.close, color: AppColors.textPrimary),
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
          ),
          const SizedBox(width: 4),
        ],
        title: Text(
          t.tr('checkout_order_code'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            children: [
              Image.asset('assets/pics/lock.png', width: 96, height: 96),
              const SizedBox(height: 16),
              Text(
                t.tr('checkout_branch_pending'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                t.tr('checkout_branch_pending_desc'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              // كارت الكود: حبة الإنتظار + QR + كود الطلب
              Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.amber.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        t.tr('checkout_awaiting_payment'),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    QrImageView(
                      data: order.orderNumber,
                      version: QrVersions.auto,
                      size: 230,
                      backgroundColor: AppColors.white,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t.tr('checkout_order_code'),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textHint,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      order.orderNumber,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // كارت الإجمالي + النقاط
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.tr('order_total'),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Text(
                          '${order.total.toStringAsFixed(2)} $cur',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    if (order.voucherCode != null &&
                        order.voucherCode!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _miniRow(
                        t.tr('order_voucher'),
                        order.voucherCode!,
                        AppColors.success,
                      ),
                    ],
                    if (order.cashbackUsed > 0) ...[
                      const SizedBox(height: 4),
                      _miniRow(
                        t.tr('order_cashback_used'),
                        '-${order.cashbackUsed.toStringAsFixed(2)} $cur',
                        AppColors.success,
                      ),
                    ],
                    if (order.networkCreditsUsed > 0) ...[
                      const SizedBox(height: 4),
                      _miniRow(
                        t.tr('network_order_used').replaceAll('{n}', '${order.networkCreditsUsed}'),
                        '-${order.networkDiscount.toStringAsFixed(2)} $cur',
                        AppColors.success,
                      ),
                    ],
                    if (order.networkCreditsShown > 0) ...[
                      const Divider(height: 18, color: AppColors.divider),
                      Row(
                        children: [
                          Image.asset('assets/pics/coin.png', width: 20, height: 20),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              t.tr(order.networkEarnPaid ? 'network_order_earned' : 'network_order_will_earn')
                                  .replaceAll('{n}', '${order.networkCreditsShown}'),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.accent),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (order.pointsEarned > 0) ...[
                      const Divider(height: 18, color: AppColors.divider),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              t.tr('order_points_earned'),
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          Image.asset(
                            'assets/pics/coin.png',
                            width: 20,
                            height: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '+${order.pointsEarned} ${t.tr('points_unit')}',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (order.rewardTitle != null &&
                  order.rewardTitle!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.successGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.successGreen.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.card_giftcard_rounded,
                        color: AppColors.successGreen,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.tr('reward_earned_title'),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.successDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              order.rewardTitle!,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.successDark,
                              ),
                            ),
                            if (order.cashbackEarned > 0)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  '+${order.cashbackEarned.toStringAsFixed(2)} ${t.tr('wallet_egp')} ${t.tr('reward_cashback_label')}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.successDark,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () =>
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        '/home',
                        (r) => false,
                        arguments: {'tab': 1},
                      ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.black,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    t.tr('checkout_branch_view_orders'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FeedbackScreen(order: order),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    backgroundColor: AppColors.white,
                    side: const BorderSide(color: AppColors.divider),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    t.tr('checkout_success_back'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniRow(String label, String value, Color color) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
