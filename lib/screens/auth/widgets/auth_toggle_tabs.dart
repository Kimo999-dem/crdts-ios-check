import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';

class AuthToggleTabs extends StatelessWidget {
  final bool isLogin;
  final VoidCallback onLoginTap;
  final VoidCallback onRegisterTap;

  const AuthToggleTabs({
    super.key,
    required this.isLogin,
    required this.onLoginTap,
    required this.onRegisterTap,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    const double gap = 4;
    const double tabHeight = 48;
    return Container(
      height: tabHeight + gap * 2,
      decoration: BoxDecoration(
        color: AppColors.tabInactiveBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(gap),
        child: Row(
          textDirection: TextDirection.ltr,
          children: [
            Expanded(
              child: GestureDetector(
                onTap: onLoginTap,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  alignment: Alignment.center,
                  height: tabHeight,
                  decoration: BoxDecoration(
                    color: isLogin
                        ? AppColors.authTabActiveBg
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    loc.tr('login_tab'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isLogin
                          ? AppColors.tabActiveText
                          : AppColors.tabInactiveText,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: onRegisterTap,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  alignment: Alignment.center,
                  height: tabHeight,
                  decoration: BoxDecoration(
                    color: !isLogin
                        ? AppColors.authTabActiveBg
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    loc.tr('register_tab'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: !isLogin
                          ? AppColors.tabActiveText
                          : AppColors.tabInactiveText,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
