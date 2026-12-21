import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';

/// The hero card on the auth screen.
///
/// Sign In uses the dark card with the inbox artwork and the welcome-back copy;
/// New Account uses the cream card with the gift artwork and the join copy.
/// Both keep the text on the right and the artwork on the left in RTL.
class AuthWelcomeSection extends StatelessWidget {
  final bool isLogin;

  const AuthWelcomeSection({super.key, this.isLogin = true});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final isDark = isLogin;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: isDark ? AppColors.authCardDark : AppColors.authRegisterCardBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          // Text first: in RTL that puts it on the right and the artwork on the
          // left, which is the arrangement in the design frames.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isLogin
                      ? '${loc.tr('welcome_title')}!'
                      : loc.tr('register_hero_title'),
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    height: 1.25,
                    color: isDark
                        ? AppColors.authCardDarkText
                        : AppColors.authRegisterCardText,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isLogin
                      ? loc.tr('welcome_subtitle')
                      : loc.tr('register_hero_subtitle'),
                  maxLines: 3,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: isDark
                        ? AppColors.authCardDarkSub
                        : AppColors.authRegisterCardSub,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Image.asset(
            isLogin ? 'assets/pics/login.png' : 'assets/pics/rewards.png',
            width: isLogin ? 84 : 96,
            height: isLogin ? 84 : 96,
          ),
        ],
      ),
    );
  }
}
