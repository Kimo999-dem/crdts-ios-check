import 'package:flutter/material.dart';
import '../../../../main_widgets/themes/themes.dart';

class RewardsEmptyState extends StatelessWidget {
  final String message;

  const RewardsEmptyState({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Icons.card_giftcard, size: 80, color: AppColors.grey400),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(fontSize: 18, color: AppColors.grey600),
          ),
        ],
      ),
    );
  }
}
