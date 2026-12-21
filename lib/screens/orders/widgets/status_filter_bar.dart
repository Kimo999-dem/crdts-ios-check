import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import 'order_status_meta.dart';

class StatusFilterBar extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;

  const StatusFilterBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: orderStatusFilters.map((f) {
          final isSel = selected == f.value;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(t.tr(f.trKey)),
              selected: isSel,
              showCheckmark: false,
              onSelected: (_) => onSelected(f.value),
              selectedColor: AppColors.accent,
              backgroundColor: AppColors.white,
              labelStyle: TextStyle(
                color: isSel ? AppColors.white : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSel ? AppColors.accent : AppColors.divider,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            ),
          );
        }).toList(),
      ),
    );
  }
}
