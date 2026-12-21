import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';

class ProfileRewardPrompts extends StatelessWidget {
  final Map<String, dynamic>? prompts;
  final Map<String, dynamic>? profile;
  final VoidCallback onCompleteProfile;
  final VoidCallback onOpenRewards;

  const ProfileRewardPrompts({
    super.key,
    required this.prompts,
    required this.profile,
    required this.onCompleteProfile,
    required this.onOpenRewards,
  });

  bool get _profileComplete {
    bool filled(dynamic v) => v != null && v.toString().trim().isNotEmpty;
    return filled(profile?['name']) &&
        filled(profile?['phone']) &&
        filled(profile?['address']) &&
        filled(profile?['avatar_url']) &&
        filled(profile?['birthday']) &&
        filled(profile?['bio']) &&
        filled(profile?['governorate']);
  }

  String _joinStores(dynamic stores) {
    if (stores is List) {
      return stores
          .map((s) => s.toString())
          .where((s) => s.isNotEmpty)
          .join('، ');
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    if (prompts == null) return const SizedBox.shrink();
    final tr = AppLocalizations.of(context).tr;

    final profilePrompt =
        prompts?['profile_completion'] as Map<String, dynamic>?;
    final birthdayPrompt = prompts?['birthday'] as Map<String, dynamic>?;

    final showProfileBox =
        profilePrompt?['available'] == true && !_profileComplete;
    final profileStores = _joinStores(profilePrompt?['stores']);

    final birthdayStores = _joinStores(birthdayPrompt?['stores']);
    final showBirthdayBox =
        birthdayPrompt?['is_today'] == true && birthdayStores.isNotEmpty;

    if (!showProfileBox && !showBirthdayBox) return const SizedBox.shrink();

    return Column(
      children: [
        if (showBirthdayBox) ...[
          _promptBox(
            icon: Icons.cake,
            color: AppColors.pink,
            background: AppColors.pinkLight,
            title: tr('birthday_prompt_title'),
            message: tr(
              'birthday_prompt_desc',
            ).replaceAll('{stores}', birthdayStores),
            actionLabel: tr('birthday_prompt_action'),
            onTap: onOpenRewards,
          ),
          const SizedBox(height: 12),
        ],
        if (showProfileBox) ...[
          _promptBox(
            icon: Icons.card_giftcard,
            color: AppColors.accent,
            background: AppColors.orangeLight,
            title: tr('profile_reward_prompt_title'),
            message: profileStores.isNotEmpty
                ? tr(
                    'profile_reward_prompt_desc',
                  ).replaceAll('{stores}', profileStores)
                : tr('profile_reward_prompt_desc_generic'),
            actionLabel: tr('profile_reward_prompt_action'),
            onTap: onCompleteProfile,
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _promptBox({
    required IconData icon,
    required Color color,
    required Color background,
    required String title,
    required String message,
    required String actionLabel,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    actionLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: color,
                      decoration: TextDecoration.underline,
                      decorationColor: color,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
