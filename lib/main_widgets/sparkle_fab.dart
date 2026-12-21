import 'package:flutter/material.dart';
import 'themes/themes.dart';

class SparkleFab extends StatelessWidget {
  final VoidCallback? onPressed;

  const SparkleFab({super.key, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: null,
      onPressed: onPressed ?? () {},
      backgroundColor: AppColors.white,
      elevation: 4,
      child: const Icon(
        Icons.auto_awesome,
        color: AppColors.textPrimary,
        size: 24,
      ),
    );
  }
}
