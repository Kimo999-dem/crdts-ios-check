import 'package:flutter/material.dart';
import '../../../../main_widgets/themes/themes.dart';

class RewardSectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  const RewardSectionHeader({
    super.key,
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.info),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.black87,
          ),
        ),
      ],
    );
  }
}
