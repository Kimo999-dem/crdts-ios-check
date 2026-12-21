import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';

/// The cream info card pinned under the auth form.
///
/// Copy lives in the translation files (`auth_note_title` / `auth_note_body`) so
/// it can be edited without touching this widget.
class AuthNoteCard extends StatelessWidget {
  const AuthNoteCard({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.authNoteBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Text first so RTL puts it on the right; the coin sits on the left,
          // matching the design frame.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  loc.tr('auth_note_title'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                    color: AppColors.authNoteText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  loc.tr('auth_note_body'),
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.authNoteText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Image.asset('assets/pics/coin.png', width: 48, height: 48),
        ],
      ),
    );
  }
}
