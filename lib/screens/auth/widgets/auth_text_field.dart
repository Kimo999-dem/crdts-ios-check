import 'package:flutter/material.dart';
import '../../../main_widgets/themes/themes.dart';

class AuthTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData icon;
  final TextInputType keyboardType;

  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        // The icon sits on the right and the typed text is left-aligned in both
        // RTL and LTR. The Row is pinned to LTR to pin that arrangement, while
        // the TextField keeps the ambient direction so Arabic input still
        // orders itself correctly inside the left-aligned box.
        Container(
          decoration: BoxDecoration(
            color: AppColors.authFieldBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.authFieldBorder),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            textDirection: TextDirection.ltr,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  textAlign: TextAlign.left,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: hint,
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textHint,
                    ),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, color: AppColors.inputIcon, size: 20),
            ],
          ),
        ),
      ],
    );
  }
}
