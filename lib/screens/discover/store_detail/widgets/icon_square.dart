import 'package:flutter/material.dart';
import '../../../../main_widgets/themes/themes.dart';

class IconSquare extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const IconSquare({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 20, color: AppColors.accent),
      ),
    );
  }
}
