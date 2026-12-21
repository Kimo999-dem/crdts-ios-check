import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';

enum StatusFilterValue { all, used, unused }

class StatusFilter extends StatelessWidget {
  final StatusFilterValue value;
  final ValueChanged<StatusFilterValue> onChanged;

  /// false drops the «الكل» tab (vouchers: available / used only).
  final bool showAll;

  const StatusFilter({
    super.key,
    required this.value,
    required this.onChanged,
    this.showAll = true,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final items = [
      if (showAll) (StatusFilterValue.all, t.tr('wallet_filter_all')),
      (StatusFilterValue.unused, t.tr('wallet_filter_unused')),
      (StatusFilterValue.used, t.tr('wallet_filter_used')),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: kPageBackground,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: items.map((it) {
            final selected = it.$1 == value;
            return Expanded(
              child: GestureDetector(
                onTap: () => onChanged(it.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Center(
                    child: Text(
                      it.$2,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: selected ? AppColors.white : AppColors.textHint,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
