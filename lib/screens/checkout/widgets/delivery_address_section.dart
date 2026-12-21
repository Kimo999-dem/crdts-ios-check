import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/address_service.dart';
import 'address_form_sheet.dart';

/// عناوين التوصيل — خانات العناوين مباشرة على الصفحة (من غير كارت أبيض)
/// + زرار الكريمي «إضافة عنوان جديد» زي الموك أب — من غير العنوان.
class DeliveryAddressSection extends StatelessWidget {
  final List<SavedAddress> savedAddresses;
  final DeliveryAddress? selected;
  final bool loading;
  final ValueChanged<DeliveryAddress> onSelectSaved;
  final VoidCallback onAddNew;
  final VoidCallback onEdit;
  final ValueChanged<SavedAddress>? onDelete;

  const DeliveryAddressSection({
    super.key,
    required this.savedAddresses,
    required this.selected,
    this.loading = false,
    required this.onSelectSaved,
    required this.onAddNew,
    required this.onEdit,
    this.onDelete,
  });

  bool _isSelected(SavedAddress s) {
    if (selected == null) return false;
    return s.governorate == selected!.governorate &&
        s.city == selected!.city &&
        s.district == selected!.district &&
        (s.houseNumber.isEmpty ? null : s.houseNumber) ==
            selected!.houseNumber &&
        s.address == (selected!.fullAddress ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (loading)
          const SkeletonSection(lines: 1)
        else ...[
          ...savedAddresses.map((s) {
            final isSel = _isSelected(s);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onSelectSaved(s.toDeliveryAddress()),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSel ? AppColors.white : AppColors.grey100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSel ? AppColors.accent : Colors.transparent,
                        width: isSel ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        // المختار: علامة صح، غيره: دايرة فاضية
                        Icon(
                          isSel ? Icons.check_circle : Icons.radio_button_off,
                          color: isSel ? AppColors.accent : AppColors.divider,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.label,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              if (s.phone.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    s.phone,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (isSel) ...[
                          GestureDetector(
                            onTap: onEdit,
                            behavior: HitTestBehavior.opaque,
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                Icons.edit_outlined,
                                size: 17,
                                color: AppColors.accentDark,
                              ),
                            ),
                          ),
                          if (onDelete != null && s.id.isNotEmpty) ...[
                            const SizedBox(width: 4),
                            GestureDetector(
                              onTap: () => onDelete!(s),
                              behavior: HitTestBehavior.opaque,
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.delete_outline,
                                  size: 17,
                                  color: AppColors.error,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),

          // ---------- زرار إضافة عنوان — كريمي زي الموك أب ----------
          GestureDetector(
            onTap: onAddNew,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: double.infinity,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.orangeLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add, size: 19, color: AppColors.accentDark),
                  const SizedBox(width: 6),
                  Text(
                    t.tr('checkout_add_new_address'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
