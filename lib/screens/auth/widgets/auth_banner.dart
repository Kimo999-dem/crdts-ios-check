import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';

class AuthBanner extends StatelessWidget {
  const AuthBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    // Screen padding instead of a hardcoded 35px on each side: the English
    // string ("The #1 loyalty program in Egypt") is wider than the available
    // width on a narrow phone and overflowed by 2.5px, painting the yellow/black
    // "RIGHT OVERFLOWED BY 2.5 PIXELS" stripe down the right edge.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        margin: const EdgeInsets.only(bottom: 24),
        decoration: BoxDecoration(
          color: AppColors.bannerBackground,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: AppColors.bannerBorder, width: 1),
        ),
        // Expanded + FittedBox: the row fills the available width and the text
        // shrinks to fit rather than overflowing, in both Arabic and English.
        child: Row(
          children: [
            // First child sits on the right in RTL, which is where the design
            // frame puts the icon.
            Image.asset('assets/pics/rewards.png', width: 18, height: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.center,
                  child: Text(
                    loc.tr('banner_text'),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.bannerText,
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
