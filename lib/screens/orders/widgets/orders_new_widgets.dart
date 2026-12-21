import 'package:flutter/material.dart';

import '../../../../config/api_config.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../shared/arabic_digits.dart';
import '../../../services/order_service.dart';
import '../order_details_page.dart';

/// Cream promo strip shown above the orders list. Hidden entirely when the
/// customer has no orders yet, so the screen never shows an empty advert.
class OrdersPromoBanner extends StatelessWidget {
  final VoidCallback? onGoToDiscover;

  const OrdersPromoBanner({super.key, this.onGoToDiscover});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return GestureDetector(
      onTap: onGoToDiscover,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5D3),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Text block fills the row; the art sits on the far side and
            // mirrors automatically with the locale.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.tr('orders_promo_title'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t.tr('orders_promo_body'),
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Image.asset(
              'assets/pics/bag.png',
              width: 64,
              height: 64,
              filterQuality: FilterQuality.high,
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom strip: a "discover more stores" prompt shown under the orders
/// list. Always visible once there are orders, regardless of totals.
class OrdersDiscoverStrip extends StatelessWidget {
  final VoidCallback? onGoToDiscover;

  const OrdersDiscoverStrip({super.key, this.onGoToDiscover});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return GestureDetector(
      onTap: onGoToDiscover,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.tr('orders_discover_title'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t.tr('orders_discover_body'),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isAr ? Icons.arrow_back : Icons.arrow_forward,
                        size: 15,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        t.tr('orders_discover_cta'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Image.asset(
              'assets/pics/discover2.png',
              width: 64,
              height: 64,
              filterQuality: FilterQuality.high,
            ),
          ],
        ),
      ),
    );
  }
}

/// Status pill shown on the order card: cream fill with the status colour as
/// text, e.g. "تم التسليم".
class _StatusPill extends StatelessWidget {
  final String status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5D3),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        t.tr('order_status_$status'),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Redesigned store-order card.
///
/// Layout top to bottom:
///   * store logo + name + status pill
///   * divider
///   * order number (trailing side)
///   * date (trailing, under the number) and price (leading)
///   * divider
///   * full-width cream "view details" button
class StoreOrderCard extends StatelessWidget {
  final CustomerOrderItem order;

  const StoreOrderCard({super.key, required this.order});

  void _openDetails(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => OrderDetailsPage(order: order)));
  }

  String _date(BuildContext context, AppLocalizations t) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final d = order.createdAt;
    final months = isAr
        ? const [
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
          ]
        : const [
            'January',
            'February',
            'March',
            'April',
            'May',
            'June',
            'July',
            'August',
            'September',
            'October',
            'November',
            'December',
          ];
    final day = isAr ? toArabicDigits(d.day.toString()) : d.day.toString();
    final year = isAr ? toArabicDigits(d.year.toString()) : d.year.toString();
    return '$day ${months[d.month - 1]} $year';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final logo = order.businessLogo;
    final hasLogo = logo != null && logo.isNotEmpty;

    return GestureDetector(
      onTap: () => _openDetails(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---- store row ----
            Row(
              children: [
                if (hasLogo)
                  ClipOval(
                    child: Image.network(
                      ApiConfig.assetUrl(logo),
                      width: 38,
                      height: 38,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _LogoFallback(),
                    ),
                  )
                else
                  const _LogoFallback(),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.businessName ?? t.tr('orders_tab_store'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        t.tr('orders_tab_store'),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textHint,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusPill(status: order.status),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, thickness: 1, color: AppColors.divider),
            const SizedBox(height: 12),

            // ---- price pinned right, code + date on the left ----
            // The Row is LTR and the code block is Expanded, so the price
            // stays glued to the right edge in both Arabic and English.
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Code and date take the leftover space on the left.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '#${order.orderNumber}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _date(context, t),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    // the whole amount: a shortened «1.4k» cannot be read back as a number
                    localizeNumber(context, order.total.toInt()),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    t.tr('wallet_egp'),
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, thickness: 1, color: AppColors.divider),
            const SizedBox(height: 14),

            // ---- details button ----
            SizedBox(
              width: double.infinity,
              height: 44,
              child: Material(
                color: const Color(0xFFFFF5D3),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _openDetails(context),
                  child: Center(
                    child: Text(
                      t.tr('orders_view_details'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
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

class _LogoFallback extends StatelessWidget {
  const _LogoFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: const BoxDecoration(
        color: AppColors.grey100,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.store, size: 18, color: AppColors.textHint),
    );
  }
}

/// Date heading shown above each run of orders, e.g.
/// "الأربع، ١٦ سبتمبر" on one side and "٣ طلبات" on the other.
class OrdersDayHeader extends StatelessWidget {
  final DateTime date;
  final int count;

  const OrdersDayHeader({super.key, required this.date, required this.count});

  static const _weekdaysAr = [
    'الإثنين',
    'الثلاثاء',
    'الأربع',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  static const _monthsAr = [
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
  static const _weekdaysEn = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _monthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static String _label(DateTime d, bool isAr) {
    final wd = isAr ? _weekdaysAr : _weekdaysEn;
    final mo = isAr ? _monthsAr : _monthsEn;
    final day = isAr ? toArabicDigits(d.day.toString()) : d.day.toString();
    return '${wd[d.weekday - 1]}، $day ${mo[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Row(
        children: [
          Text(
            t
                .tr('orders_count_label')
                .replaceAll('{count}', localizeNumber(context, count)),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          Text(
            _label(date, isAr),
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
