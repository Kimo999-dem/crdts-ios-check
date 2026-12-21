import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../l10n/locale_provider.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          Text(
            loc.tr('app_name'),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 6),
          Image.asset('assets/pics/Fav.png', width: 24, height: 24),
          const Spacer(),
          GestureDetector(
            onTap: toggleLocale,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.tabInactiveBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: ValueListenableBuilder<Locale>(
                valueListenable: localeNotifier,
                builder: (context, locale, _) {
                  return Text(
                    locale.languageCode == 'ar' ? 'EN' : 'عربي',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
