import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import 'order_status_meta.dart';

/// Pill filter row for the redesigned orders screen. The selected chip is
/// solid black, the rest are soft grey — matching the design rather than the
/// accent-coloured ChoiceChip used elsewhere.
class OrdersFilterBar extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;

  const OrdersFilterBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      // Row.spacing rather than a Padding per chip, so the gap is identical
      // between every pair and nothing looks glued together.
      child: Row(
        spacing: 12,
        children: orderStatusFiltersShort.map((f) {
          final isSel = selected == f.value;
          return GestureDetector(
            onTap: () => onSelected(f.value),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              decoration: BoxDecoration(
                color: isSel ? AppColors.black : AppColors.grey200,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                t.tr(f.trKey),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSel ? AppColors.white : AppColors.textSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
