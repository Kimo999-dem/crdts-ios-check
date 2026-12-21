import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';

class AuthPasswordField extends StatelessWidget {
  final TextEditingController controller;
  final bool obscure;
  final VoidCallback onToggleVisibility;
  final VoidCallback? onForgotPassword;
  final bool isConfirm;

  const AuthPasswordField({
    super.key,
    required this.controller,
    required this.obscure,
    required this.onToggleVisibility,
    this.onForgotPassword,
    this.isConfirm = false,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              loc.tr(isConfirm ? 'confirm_password_label' : 'password_label'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            if (onForgotPassword != null)
              GestureDetector(
                onTap: onForgotPassword,
                child: Text(
                  loc.tr('forgot_password'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.link,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscure,
          decoration: InputDecoration(
            hintText: '••••••••',
            prefixIcon: const Icon(
              Icons.lock_outline,
              color: AppColors.inputIcon,
            ),
            suffixIcon: GestureDetector(
              onTap: onToggleVisibility,
              child: Icon(
                obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: AppColors.inputIcon,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
