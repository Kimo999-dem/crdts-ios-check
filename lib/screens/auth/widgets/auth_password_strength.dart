import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';

enum PasswordStrength { weak, medium, strong }

PasswordStrength computePasswordStrength(String password) {
  if (password.length < 6) return PasswordStrength.weak;
  final hasLetters = password.contains(RegExp(r'[a-zA-Z\u0600-\u06FF]'));
  final hasDigits = password.contains(RegExp(r'[0-9]'));
  final hasSpecial = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));
  if (hasLetters && hasDigits && hasSpecial && password.length >= 8) {
    return PasswordStrength.strong;
  }
  if (hasLetters && hasDigits) return PasswordStrength.medium;
  return PasswordStrength.weak;
}

class AuthPasswordStrength extends StatelessWidget {
  final String password;

  const AuthPasswordStrength({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context);
    final strength = computePasswordStrength(password);
    final double fill;
    final Color color;
    final String label;
    switch (strength) {
      case PasswordStrength.weak:
        fill = 0.33;
        color = AppColors.error;
        label = loc.tr('password_weak');
      case PasswordStrength.medium:
        fill = 0.66;
        color = AppColors.warning;
        label = loc.tr('password_medium');
      case PasswordStrength.strong:
        fill = 1.0;
        color = AppColors.success;
        label = loc.tr('password_strong');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 4,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      color: AppColors.inputBorder,
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: constraints.maxWidth * fill,
                      height: 4,
                      color: color,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
