import 'package:flutter/material.dart';
import '../../../main_widgets/themes/themes.dart';

/// عدّد الكمية بالشكل الجديد: [− (دايرة فاتحة)] [العدد] [+ (دايرة سودا)]
/// زي الموك أب — مقاس 44 عرض ~150 ودكنسة أوطى.
class CartStepper extends StatelessWidget {
  final int quantity;
  final ValueChanged<int> onChanged;

  const CartStepper({
    super.key,
    required this.quantity,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      width: 148,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Row(
        children: [
          // ناقص — دايرة فاتحة، وبيتقفل لما العدد واحد
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: quantity > 1 ? () => onChanged(quantity - 1) : null,
            child: Opacity(
              opacity: quantity > 1 ? 1 : 0.35,
              child: Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: AppColors.grey100,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.remove,
                  size: 16,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          const Spacer(),
          Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          // زايد — دايرة سودا زي الموك أب
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(quantity + 1),
            child: Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                color: AppColors.black,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, size: 16, color: AppColors.white),
            ),
          ),
        ],
      ),
    );
  }
}
