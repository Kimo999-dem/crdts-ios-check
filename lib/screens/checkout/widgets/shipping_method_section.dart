import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/shipping_service.dart';

/// طريقة الشحن — كارت أبيض فيه العنوان جوه زي موك المستخدم،
/// والمناطق الخيارات؛ ولما مفيش خيارات: النص + صورة العربية (car.png) شمال.
class ShippingMethodSection extends StatelessWidget {
  final List<ShippingZoneItem> zones;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final bool freeShipping;

  /// Products value of the cart — decides the branch free-delivery fee.
  final double subtotal;

  const ShippingMethodSection({
    super.key,
    required this.zones,
    required this.selectedId,
    required this.onSelect,
    this.freeShipping = false,
    this.subtotal = 0,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------- العنوان جوه الكارت زي الموك ----------
          Text(
            t.tr('checkout_shipping_method'),
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),

          if (freeShipping)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.orangeLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 18,
                    color: AppColors.accentDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t.tr('checkout_free_delivery'),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          if (zones.isEmpty)
            // ---------- حالة الاتصال: النص + صورة العربية شمال زي الموك ----------
            Row(
              children: [
                Expanded(
                  child: Text(
                    t.tr('checkout_no_shipping'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Image.asset(
                  'assets/pics/car.png',
                  width: 44,
                  height: 44,
                  fit: BoxFit.contain,
                ),
              ],
            )
          else
            ...zones.map((z) {
              final isSelected = z.id == selectedId;
              // Outside the branch delivery hours the zone shows but can't be picked.
              final closed = !z.deliveryOpen;
              final fee = z.feeFor(subtotal);
              final meta = [
                if ((z.governorate ?? '').isNotEmpty) z.governorate!,
                if (z.etaLabel(isAr) != null) z.etaLabel(isAr)!,
              ].join(' · ');
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GestureDetector(
                  onTap: freeShipping || closed ? null : () => onSelect(z.id),
                  behavior: HitTestBehavior.opaque,
                  child: Opacity(
                    opacity: closed ? 0.5 : 1,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.white : AppColors.grey100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.accent
                              : Colors.transparent,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          // صورة العربية — يمين زي الموك أب
                          Image.asset(
                            'assets/pics/car.png',
                            width: 30,
                            height: 30,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  z.displayName(isAr),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                if (meta.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      meta,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                if (closed)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      isAr
                                          ? 'التوصيل متاح في مواعيد الفرع بس'
                                          : 'Delivery only during branch hours',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.error,
                                      ),
                                    ),
                                  )
                                else if (z.freeDeliveryFrom > 0)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      t
                                          .tr('checkout_free_over')
                                          .replaceAll(
                                            '{amount}',
                                            z.freeDeliveryFrom.toStringAsFixed(
                                              0,
                                            ),
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  )
                                else if (z.branchId == null &&
                                    z.freeShippingThreshold != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      t
                                          .tr('checkout_free_over')
                                          .replaceAll(
                                            '{amount}',
                                            z.freeShippingThreshold!
                                                .toStringAsFixed(0),
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            freeShipping || fee == 0
                                ? t.tr('checkout_free_delivery')
                                : '${fee.toStringAsFixed(2)} ج.م',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: freeShipping || fee == 0
                                  ? AppColors.successDark
                                  : AppColors.accentDark,
                            ),
                          ),
                          const SizedBox(width: 10),
                          // دايرة الاختيار — شمال زي الموك أب
                          _ZoneRadio(selected: isSelected),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _ZoneRadio extends StatelessWidget {
  final bool selected;

  const _ZoneRadio({required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.white,
        border: Border.all(
          color: selected ? AppColors.accent : AppColors.divider,
          width: selected ? 2 : 1.5,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
              ),
            )
          : null,
    );
  }
}
