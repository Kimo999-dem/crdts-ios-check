import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';

class AuthFooter extends StatelessWidget {
  final VoidCallback onAction;
  final bool isLogin;

  const AuthFooter({super.key, required this.onAction, this.isLogin = true});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    // The English pair ("Don't have an account? Create new account") is wider
    // than a narrow phone, which overflowed the Row. Scale both halves down
    // together instead of letting either one clip.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            loc.tr(isLogin ? 'no_account' : 'has_account'),
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onAction,
            child: Text(
              loc.tr(isLogin ? 'create_account' : 'login_link'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.link,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
