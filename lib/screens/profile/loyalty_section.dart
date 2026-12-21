import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../main_widgets/themes/themes.dart';
import 'widgets/profile_store_programs_button.dart';

/// Two artwork cards side by side — used for "rewards" and "saved offers".
class ProfileArtworkCard extends StatelessWidget {
  final String asset;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const ProfileArtworkCard({
    super.key,
    required this.asset,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
        decoration: _profileCardDecoration(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(asset, width: 56, height: 56, fit: BoxFit.contain),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textHint,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders a PNG or an SVG from `assets/pics` at the same box size, so the
/// artwork stays crisp at any scale.
class ProfileArtwork extends StatelessWidget {
  final String asset;
  final double size;

  const ProfileArtwork({super.key, required this.asset, this.size = 44});

  bool get _isSvg => asset.toLowerCase().endsWith('.svg');

  @override
  Widget build(BuildContext context) {
    if (_isSvg) {
      return SvgPicture.asset(asset, width: size, height: size);
    }
    return Image.asset(asset, width: size, height: size, fit: BoxFit.contain);
  }
}

/// Full-width settings row: artwork on the start side, copy beside it and
/// the chevron on the end side. The artwork sits straight on the card —
/// no coloured box behind it.
class ProfileActionRow extends StatelessWidget {
  final String asset;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Color? subtitleColor;
  final Color? titleColor;
  final Color background;

  const ProfileActionRow({
    super.key,
    required this.asset,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.subtitleColor,
    this.titleColor,
    this.background = AppColors.white,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            ProfileArtwork(asset: asset),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: titleColor ?? AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: subtitleColor ?? AppColors.textHint,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Auto-mirrored: points left in Arabic, right in English.
            const Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: AppColors.textHint,
            ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _profileCardDecoration() {
  return BoxDecoration(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(18),
    boxShadow: [
      BoxShadow(
        color: AppColors.black.withValues(alpha: 0.05),
        blurRadius: 16,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

/// Builds the "loyalty & rewards" block: the two artwork cards on top, then
/// the expiring-points / tier-perks / gift-card rows.
class ProfileLoyaltySection extends StatelessWidget {
  final String Function(String) tr;
  final String giftCardBalance;
  final VoidCallback onRewards;
  final VoidCallback onSavedOffers;
  final VoidCallback onExpiringPoints;
  final VoidCallback onTierPerks;
  final VoidCallback onStorePrograms;
  final VoidCallback onGiftCards;

  const ProfileLoyaltySection({
    super.key,
    required this.tr,
    required this.giftCardBalance,
    required this.onRewards,
    required this.onSavedOffers,
    required this.onExpiringPoints,
    required this.onTierPerks,
    required this.onStorePrograms,
    required this.onGiftCards,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('profile_loyalty_rewards'),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ProfileArtworkCard(
                  asset: 'assets/pics/rewards.png',
                  title: tr('profile_my_rewards'),
                  subtitle: tr('profile_my_rewards_desc'),
                  onTap: onRewards,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ProfileArtworkCard(
                  asset: 'assets/pics/offers.png',
                  title: tr('profile_saved_offers'),
                  subtitle: tr('profile_saved_offers_desc'),
                  onTap: onSavedOffers,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ProfileActionRow(
          asset: 'assets/pics/coin.png',
          title: tr('profile_expiring_points'),
          subtitle: tr(
            'profile_expiring_points_sub',
          ).replaceAll('{count}', '0'),
          subtitleColor: AppColors.error,
          onTap: onExpiringPoints,
        ),
        ProfileActionRow(
          asset: 'assets/pics/discover2.png',
          title: tr('profile_next_tier_perks'),
          subtitle: tr('profile_next_tier_perks_desc'),
          // The tier row is the highlighted one.
          background: const Color(0xFFFDF3D7),
          onTap: onTierPerks,
        ),
        // «برامج ولاء متاجرك» — opens the wallet's loyalty tiers.
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ProfileStoreProgramsButton(onTap: onStorePrograms),
        ),
        ProfileActionRow(
          asset: 'assets/pics/gifts.png',
          title: tr('profile_gift_cards_balance'),
          subtitle: giftCardBalance,
          onTap: onGiftCards,
        ),
      ],
    );
  }
}
