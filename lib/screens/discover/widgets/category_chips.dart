import 'package:flutter/material.dart';

import '../../../main_widgets/themes/themes.dart';

/// One chip of the «اكتشف» category row.
class DiscoverChip {
  final String value;
  final String label;

  const DiscoverChip(this.value, this.label);
}

/// The «اكتشف» category row: «الكل» then the stores' categories as pills
/// that scroll sideways; the selected one is solid black.
class DiscoverCategoryChips extends StatelessWidget {
  final List<DiscoverChip> chips;
  final String selected;
  final ValueChanged<String> onSelected;

  const DiscoverCategoryChips({
    super.key,
    required this.chips,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final chip = chips[i];
          final active = chip.value == selected;
          return GestureDetector(
            onTap: () => onSelected(chip.value),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? AppColors.authCardDark : AppColors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: active
                      ? AppColors.authCardDark
                      : AppColors.authFormCardBorder,
                ),
              ),
              child: Text(
                chip.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? AppColors.white : AppColors.textPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
